"""Public-port AXI-stream scoreboard; no internal reads/writes or idle-ready policy."""
import random
from collections import deque
import cocotb
from cocotb.triggers import Timer


def format_word(data, enable, invert, extend):
    data &= 0xffffff
    if not enable:
        return data
    sign = ((data >> 23) & 1) ^ invert
    return (data & 0x7fffff) | (sign << 23) | (0xff000000 if extend and sign else 0)


@cocotb.test()
async def test_axis_upscale_handshake(dut):
    queue = deque()
    stalled = None
    cycle = 0
    counts = {'accepted': 0, 'delivered': 0, 'flushed': 0, 'stall_cycles': 0}
    dut.clk.value = 0

    async def step(beat=None, ready=1, reset=False):
        nonlocal stalled, cycle
        cycle += 1
        data, enable, invert, extend = beat or (0, 0, 0, 0)
        dut.resetn.value = int(not reset)
        dut.s_axis_valid.value = int(beat is not None)
        dut.s_axis_data.value = data
        dut.dfmt_enable.value = enable
        dut.dfmt_type.value = invert
        dut.dfmt_se.value = extend
        dut.m_axis_ready.value = ready
        await Timer(5, units='ns')
        valid = 0 if reset else int(dut.m_axis_valid.value)
        try:
            output = None if reset else int(dut.m_axis_data.value)
        except ValueError:
            output = None
        output_text = 'unresolved' if output is None else f'0x{output:08x}' 
        accepted = bool(beat is not None and int(dut.s_axis_ready.value) and not reset)
        if reset:
            counts['flushed'] += len(queue)
            queue.clear()
            stalled = None
        else:
            if stalled is not None:
                assert valid == 1 and output == stalled, (
                    f'Cycle {cycle}: stalled output changed; expected m_axis_valid=1 '
                    f'm_axis_data=0x{stalled:08x}, got valid={valid} data={output_text}')
            if valid:
                assert output is not None, f'Cycle {cycle}: valid output data is unresolved'
                assert queue, f'Cycle {cycle}: output valid without a previously accepted input (duplicate or zero-cycle bypass)'
                assert output == queue[0], (
                    f'Cycle {cycle}: output mismatch; expected 0x{queue[0]:08x}, got 0x{output:08x}')
            if valid and ready:
                queue.popleft()
                counts['delivered'] += 1
            stalled = output if valid and not ready else None
            if stalled is not None:
                counts['stall_cycles'] += 1
            if accepted:
                queue.append(format_word(*beat))
                counts['accepted'] += 1
            assert len(queue) <= 1, f'Cycle {cycle}: more than one undelivered beat accepted by a single-stage DUT'
        dut.clk.value = 1
        await Timer(5, units='ns')
        if reset:
            assert int(dut.m_axis_valid.value) == 0, 'Synchronous reset must clear m_axis_valid after rising edge'
            assert int(dut.m_axis_data.value) == 0, 'Synchronous reset must clear m_axis_data after rising edge'
        dut.clk.value = 0
        return accepted

    async def drain():
        for _ in range(12):
            await step()
            if not queue:
                # Additional empty cycles catch repeated delivery of the final beat.
                for _ in range(3):
                    await step()
                return
        assert False, f'Output failed to drain: {len(queue)} accepted beat(s) missing'

    async def send(beats, randomized=False):
        idx = 0
        pending = None
        for tick in range(max(32, len(beats) * 24)):
            if pending is None and idx < len(beats) and (not randomized or random.random() < 0.8):
                pending = beats[idx]
            ready = int(random.random() < 0.55) if randomized else 1
            if await step(pending, ready):
                idx += 1
                pending = None
            if idx == len(beats):
                await drain()
                return
        assert False, f'Input progress timeout: accepted {idx}/{len(beats)} offered beats'

    await step(reset=True)
    await step(reset=True)
    await step()
    # Force an accepted beat to encounter a downstream stall. The upstream has
    # completed its transfer and may deassert valid; output must retain the beat.
    beat = (0x123456, 0, 0, 0)
    for _ in range(12):
        if await step(beat):
            break
    else:
        assert False, 'DUT never accepted initial directed beat'
    for _ in range(6):
        await step(ready=0)
    await drain()

    directed = [(value, enable, invert, extend)
                for enable in (0, 1) for invert in (0, 1) for extend in (0, 1)
                for value in (0, 4, 0x7fffff, 0x800000, 0x800004, 0xffffff)]
    await send(directed)
    await send([(random.getrandbits(24), random.randrange(2), random.randrange(2), random.randrange(2))
                for _ in range(128)], randomized=True)

    # Reset explicitly flushes one accepted, undelivered beat.
    for _ in range(12):
        if await step((0x800004, 1, 1, 1)):
            break
    else:
        assert False, 'DUT never accepted pre-reset beat'
    await step(ready=0)
    await step(ready=0, reset=True)
    await step()
    await send([(0xabcdef, 1, 0, 1), (0xabcdef, 1, 0, 1), (1, 0, 1, 1)])
    assert counts['accepted'] == counts['delivered'] + counts['flushed'], f'Transfer conservation failed: {counts}'
    assert counts['stall_cycles'] >= 6, f'Directed stall not exercised: {counts}'
    dut._log.info('AXI public contract coverage: %s', counts)
