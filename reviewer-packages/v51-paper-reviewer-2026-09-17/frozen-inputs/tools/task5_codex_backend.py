"""Codex transport adapter for the existing TASK5 drivers (no evaluator logic)."""
from pathlib import Path
import json
import os
import shutil
import shlex

CODEX_BIN = '/Users/shuqingzhao/.local/bin/codex'
KEY_FILE = Path("/Users/shuqingzhao/.codex/credentials/openai.key")
DISABLED = ('apps', 'plugins', 'hooks', 'memories', 'multi_agent', 'multi_agent_v2',
            'browser_use', 'browser_use_external', 'computer_use', 'in_app_browser',
            'image_generation', 'shell_snapshot', 'skill_mcp_dependency_install',
            'workspace_dependencies', 'tool_suggest', 'tool_search', 'tool_search_always_defer_mcp_tools')


def settings():
    return '\n'.join(['model = "gpt-5.5"', 'model_reasoning_effort = "medium"',
                      'web_search = "disabled"', 'project_doc_max_bytes = 0',
                      '[features]'] + [f'{f} = false' for f in DISABLED]) + '\n'


def command(lane, attempt_dir, model="gpt-5.5", effort="medium"):
    cmd = ['/Users/shuqingzhao/github/arch-com/mcp/.venv/bin/python3',
                str(Path(__file__).resolve().parent / 'task5_mcp_appserver.py'),
                '--model', model, '--effort', effort,
                '--record', str(attempt_dir)]
    if lane['mcp']:
        cmd += ['--mcp', str(attempt_dir / 'mcp.json')]
    return cmd


def exec_command(lane, attempt_dir, model="gpt-5.5", effort="medium"):
    cmd = [CODEX_BIN, 'exec', '--model', model, '--json', '--ephemeral',
           '--skip-git-repo-check', '--ignore-user-config', '--ignore-rules',
           '--dangerously-bypass-approvals-and-sandbox',
           '-c', f'model_reasoning_effort={json.dumps(effort)}', '-c', 'web_search="disabled"',
           '-c', 'project_doc_max_bytes=0']
    for feature in DISABLED:
        cmd += ['--disable', feature]
    for key, value in {
        'model_provider': 'openai-benchmark',
        'model_catalog_json': str(Path(__file__).resolve().parent.parent / 'openai-models.json'),
        'model_providers.openai-benchmark.name': 'OpenAI benchmark API',
        'model_providers.openai-benchmark.base_url': 'https://api.openai.com/v1',
        'model_providers.openai-benchmark.wire_api': 'responses',
        'model_providers.openai-benchmark.supports_websockets': False,
        'model_providers.openai-benchmark.auth.command': '/bin/cat',
        'model_providers.openai-benchmark.auth.args': [str(KEY_FILE)],
    }.items():
        cmd += ['-c', f'{key}={json.dumps(value)}']
    # No user config or plugins are loaded; only this lane's explicit MCP exists.
    if lane['mcp']:
        servers = json.loads((attempt_dir / 'mcp.json').read_text())['mcpServers']
        for name, cfg in servers.items():
            for key, value in cfg.items():
                if isinstance(value, dict):
                    for k, v in value.items():
                        cmd += ['-c', f'mcp_servers.{name}.{key}.{k}={json.dumps(v)}']
                else:
                    cmd += ['-c', f'mcp_servers.{name}.{key}={json.dumps(value)}']
    return cmd + ['-']


def isolate_env(env, sandbox, dry_run):
    # Change HOME only in the child environment; never alter the coordinator's HOME.
    # Even an explicit advise/learn-index command therefore cannot read the user's store.
    env.pop('CLAUDE_CONFIG_DIR', None)
    env.pop('CLAUDE_CODE_DISABLE_AUTO_MEMORY', None)
    profile = sandbox / '.codex'
    home = sandbox / '.home'
    profile.mkdir(mode=0o700, exist_ok=True)
    home.mkdir(mode=0o700, exist_ok=True)
    env.update(HOME=str(home), CODEX_HOME=str(profile), ARCH_NO_LEARN='1')
    # macOS /etc/zprofile runs path_helper; restore the pinned PATH afterward.
    # Only private per-attempt profiles are written, never the user's home.
    shell_profile = 'export PATH=' + shlex.quote(env['PATH']) + '\n'
    for name in ('.zprofile', '.zshrc', '.bash_profile', '.bashrc'):
        (home / name).write_text(shell_profile)
    env['ZDOTDIR'] = str(home)
    env['BASH_ENV'] = str(home / '.bashrc')
    if not dry_run and not KEY_FILE.is_file():
        raise RuntimeError('OpenAI key file unavailable')
    return env


def parse_stream(path):
    # The raw transport is retained verbatim in stream.jsonl. Never infer counters
    # from terminal output or silently substitute zero for missing telemetry.
    events = [json.loads(line) for line in path.read_text().splitlines() if line.strip()]
    completed = [e for e in events if e.get('type') == 'turn.completed']
    completion_index = max((i for i, e in enumerate(events) if e.get('type') == 'turn.completed'), default=-1)
    recovered = [e for i, e in enumerate(events)
                 if i < completion_index and e.get('type') == 'error'
                 and e.get('message', '').startswith('Reconnecting...')]
    errors = [e for i, e in enumerate(events)
              if e.get('type') in ('error', 'turn.failed')
              and not (i < completion_index and e.get('type') == 'error'
                       and e.get('message', '').startswith('Reconnecting...'))]
    calls, advise, messages = [], [], []
    for e in events:
        if e.get('type') != 'item.completed':
            continue
        item = e.get('item', {})
        kind = item.get('type')
        if kind == 'agent_message':
            messages.append(item.get('text', ''))
        elif kind == 'mcp_tool_call':
            tool = item.get('tool', '')
            calls.append(f"mcp__{item.get('server', '')}__{tool}")
            if tool == 'arch_advise':
                advise.append({'query': item.get('arguments'), 'result': item.get('result')})
        elif kind in ('command_execution', 'file_change', 'web_search', 'collab_tool_call'):
            # Exec exposes item categories, not every underlying function name.
            calls.append(kind)
    result = None
    if completed:
        u = completed[-1]['usage']
        for key in ('input_tokens', 'cached_input_tokens', 'output_tokens'):
            if not isinstance(u.get(key), int) or u[key] < 0:
                raise ValueError(f'Missing or invalid Codex counter: {key}')
        if u['cached_input_tokens'] > u['input_tokens']:
            raise ValueError('Cached tokens exceed total input')
        result = {'subtype': 'error' if errors else 'success', 'is_error': bool(errors),
                  'result': messages[-1] if messages else '', 'raw_turn_completed': completed[-1], 'recovered_transport_errors': recovered,
                  'usage': {'input_tokens': u['input_tokens'] - u['cached_input_tokens'],
                            'output_tokens': u['output_tokens'],
                            'cache_read_input_tokens': u['cached_input_tokens'],
                            'cache_creation_input_tokens': None},
                  'telemetry_notes': 'Normalized Codex counters. Cache-write and API duration unavailable; null is not zero.'}
    return {'init': next((e for e in events if e.get('type') == 'thread.started'), {}),
            'result': result, 'tool_calls': calls, 'arch_advise': advise, 'n_events': len(events)}
