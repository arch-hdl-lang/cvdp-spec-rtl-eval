"""Run the same Codex CLI with eager dynamic functions relayed to stdio MCP.

stdout retains the exec-style event contract used by run_lane. Original app-server
notifications and real MCP results are separately retained for auditing.
"""
import argparse
import asyncio
import json
import os
from pathlib import Path
import sys
import shutil
from contextlib import AsyncExitStack

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client
import task5_codex_backend as backend


def emit(event):
    print(json.dumps(event), flush=True)


def model_tool_result(payload):
    """Present MCP text directly; retain distinct structured data and errors."""
    content = payload.get('content') or []
    if any(block.get('type') != 'text' for block in content):
        # Preserve legacy behavior for non-text tools, which this text-only
        # ARCH bridge does not yet render natively. Never silently drop data.
        items = [{'type': 'inputText', 'text': json.dumps(payload)}]
    else:
        items = [{'type': 'inputText', 'text': block['text']} for block in content]
        structured = payload.get('structuredContent')
        duplicate = len(content) == 1 and structured == {'result': content[0]['text']}
        if structured is not None and not duplicate:
            items.append({'type': 'inputText',
                          'text': json.dumps(structured, ensure_ascii=False, indent=2)})
    return {'success': not payload.get('isError', False), 'contentItems': items}


async def run(args, prompt):
    record = Path(args.record)
    record.mkdir(parents=True, exist_ok=True)
    lane = {'mcp': False}
    # Reuse the exact provider, model catalog, and disabled-feature configuration.
    existing = backend.exec_command(lane, record, args.model, args.effort)
    flags = []
    for i, arg in enumerate(existing):
        if arg in ('-c', '--disable', '--enable'):
            flags.extend([arg, existing[i+1]])
    cmd = [backend.CODEX_BIN, 'app-server', '--stdio', *flags]
    config = json.loads(Path(args.mcp).read_text())['mcpServers'] if args.mcp else {}
    async with AsyncExitStack() as stack:
        tools = {}
        dynamic = []
        instructions = []
        for server, cfg in config.items():
            streams = await stack.enter_async_context(stdio_client(StdioServerParameters(
                command=cfg['command'], args=cfg.get('args', []), env=cfg.get('env'))))
            session = await stack.enter_async_context(ClientSession(*streams))
            init = await session.initialize()
            if init.instructions:
                instructions.append(init.instructions)
            listed = await session.list_tools()
            for tool in listed.tools:
                # Codex reserves the mcp__ prefix for its built-in MCP router.
                name = tool.name
                if name in tools:
                    raise RuntimeError(f'Duplicate MCP tool name: {name}')
                tools[name] = (session, server, tool.name)
                dynamic.append({'type': 'function', 'name': name,
                    'description': tool.description or '', 'inputSchema': tool.inputSchema,
                    'deferLoading': False})
        (record/'bridge-config.json').write_text(json.dumps({
            'argv': cmd, 'model': args.model, 'effort': args.effort,
            'dynamic_tools': dynamic, 'ephemeral': True,
            'transport': 'codex-app-server-eager-mcp-functions',
            'mcp_result_format': 'text-blocks-v1'}, indent=2)+'\n')
        raw = stack.enter_context((record/'appserver-events.jsonl').open('w'))
        audit = stack.enter_context((record/'mcp-relay.jsonl').open('w'))
        proc = await asyncio.create_subprocess_exec(*cmd, stdin=asyncio.subprocess.PIPE,
            stdout=asyncio.subprocess.PIPE, stderr=sys.stderr, limit=8*1024*1024)
        usage = None
        turn_end = None
        requests = {}
        request_id = 0
        thread_id = None

        async def send(msg):
            proc.stdin.write((json.dumps(msg)+'\n').encode())
            await proc.stdin.drain()

        async def event(msg):
            nonlocal usage, turn_end
            method = msg.get('method')
            p = msg.get('params', {})
            if method == 'item/tool/call' and 'id' in msg:
                name = p['tool']
                if name not in tools:
                    await send({'id': msg['id'], 'result': {'success': False,
                        'contentItems': [{'type': 'inputText', 'text': 'Unknown MCP function'}]}})
                    return
                session, server, tool = tools[name]
                result = await session.call_tool(tool, p['arguments'])
                payload = result.model_dump(mode='json')
                audit.write(json.dumps({'call_id': p['callId'], 'server': server,
                    'tool': tool, 'arguments': p['arguments'], 'result': payload})+'\n')
                audit.flush()
                emit({'type': 'item.completed', 'item': {'id': p['callId'],
                    'type': 'mcp_tool_call', 'server': server, 'tool': tool,
                    'arguments': p['arguments'], 'result': payload,
                    'status': 'failed' if result.isError else 'completed'}})
                # The complete payload remains in the audit and normalized
                # telemetry above; only model-facing presentation changes.
                await send({'id': msg['id'], 'result': model_tool_result(payload)})
            elif 'id' in msg and method:
                await send({'id': msg['id'], 'error': {'code': -32601,
                    'message': 'Unsupported server request in unattended benchmark'}})
                raise RuntimeError(f'Unexpected server request: {method}')
            elif 'id' in msg:
                requests[msg['id']] = msg
            elif method == 'thread/tokenUsage/updated':
                usage = p['tokenUsage']['total']
            elif method == 'turn/started':
                emit({'type': 'turn.started'})
            elif method == 'item/completed':
                item = p['item']
                kind = item['type']
                normalized = None
                if kind == 'agentMessage':
                    normalized = {'id': item['id'], 'type': 'agent_message', 'text': item['text']}
                elif kind == 'commandExecution':
                    normalized = {'id': item['id'], 'type': 'command_execution',
                        'command': item.get('command'), 'aggregated_output': item.get('aggregatedOutput', ''),
                        'exit_code': item.get('exitCode'), 'status': item.get('status')}
                elif kind == 'fileChange':
                    normalized = {**item, 'type': 'file_change'}
                if normalized:
                    emit({'type': 'item.completed', 'item': normalized})
            elif method == 'turn/completed':
                turn_end = p['turn']
            elif method == 'error':
                if not p.get('willRetry', False):
                    emit({'type': 'error', 'message': p.get('error', {}).get('message', 'App-server error')})

        async def read():
            line = await proc.stdout.readline()
            if not line:
                raise RuntimeError('App-server exited before completion')
            msg = json.loads(line)
            raw.write(json.dumps(msg)+'\n')
            raw.flush()
            await event(msg)

        async def rpc(method, params):
            nonlocal request_id
            request_id += 1
            i = request_id
            await send({'id': i, 'method': method, 'params': params})
            while i not in requests:
                await read()
            response = requests.pop(i)
            if 'error' in response:
                raise RuntimeError(f'{method}: {response["error"]}')
            return response['result']

        try:
            await rpc('initialize', {'clientInfo': {'name': 'task5_nano_benchmark', 'version': '1.0'},
                                     'capabilities': {'experimentalApi': True}})
            await send({'method': 'initialized'})
            started = await rpc('thread/start', {'model': args.model,
                'modelProvider': 'openai-benchmark', 'cwd': os.getcwd(), 'ephemeral': True,
                'approvalPolicy': 'never', 'sandbox': 'danger-full-access',
                'dynamicTools': dynamic, 'developerInstructions': '\n\n'.join(instructions)})
            if started.get('model') != args.model:
                raise RuntimeError('App-server did not select the requested model')
            thread_id = started['thread']['id']
            emit({'type': 'thread.started', 'thread_id': thread_id})
            from task5_artifact_check import check_artifact, completion_prompt
            validation_path = record/'artifact-config.json'
            validation = json.loads(validation_path.read_text()) if validation_path.exists() else None
            turns = []
            next_prompt = prompt
            followups = validation['max_followups'] if validation else 0
            for turn_number in range(followups + 1):
                turn_end = None
                await rpc('turn/start', {'threadId': thread_id, 'model': args.model,
                    'effort': args.effort, 'summary': 'none',
                    'input': [{'type': 'text', 'text': next_prompt}]})
                while turn_end is None:
                    await read()
                if turn_end['status'] != 'completed':
                    raise RuntimeError(f'Codex turn ended with {turn_end["status"]}: {turn_end.get("error")}')
                if usage is None:
                    raise RuntimeError('Missing authoritative Codex usage telemetry')
                checked = await asyncio.to_thread(check_artifact, validation, os.getcwd()) if validation else {'status': 'unchecked'}
                snapshot = record/'artifact-turns'/f'turn_{turn_number:02d}'
                snapshot.mkdir(parents=True, exist_ok=True)
                if validation:
                    candidate = Path.cwd()/validation['filename']
                    if candidate.exists():
                        shutil.copyfile(candidate, snapshot/validation['filename'])
                (snapshot/'usage.json').write_text(json.dumps(usage, indent=2)+'\n')
                turns.append({'turn': turn_number, 'check': checked, 'cumulative_usage': dict(usage)})
                (record/'artifact-completion.json').write_text(json.dumps({
                    'max_followups': followups, 'followups_used': turn_number,
                    'raw_check': turns[0]['check']['status'], 'final_check': checked['status'],
                    'turns': turns}, indent=2)+'\n')
                if checked['status'] in ('pass', 'unchecked') or turn_number == followups:
                    break
                next_prompt = completion_prompt(checked, turn_number+1, followups)
                (record/f'artifact-followup-{turn_number+1}.txt').write_text(next_prompt+'\n')
            if usage is None:
                raise RuntimeError('Missing authoritative Codex usage telemetry')
            emit({'type': 'turn.completed', 'usage': {
                'input_tokens': usage['inputTokens'], 'cached_input_tokens': usage['cachedInputTokens'],
                'output_tokens': usage['outputTokens'], 'reasoning_output_tokens': usage['reasoningOutputTokens']}})
        finally:
            if proc.returncode is None:
                proc.terminate()
                try:
                    await asyncio.wait_for(proc.wait(), 5)
                except asyncio.TimeoutError:
                    proc.kill()
                    await proc.wait()


if __name__ == '__main__':
    p = argparse.ArgumentParser()
    p.add_argument('--model', required=True)
    p.add_argument('--effort', required=True)
    p.add_argument('--mcp')
    p.add_argument('--record', required=True)
    args = p.parse_args()
    try:
        asyncio.run(run(args, sys.stdin.read()))
    except Exception as exc:
        def details(e):
            children = getattr(e, 'exceptions', None)
            return '; '.join(details(x) for x in children) if children else f'{type(e).__name__}: {e}'
        emit({'type': 'turn.failed', 'error': {'message': details(exc)}})
        raise SystemExit(1)
