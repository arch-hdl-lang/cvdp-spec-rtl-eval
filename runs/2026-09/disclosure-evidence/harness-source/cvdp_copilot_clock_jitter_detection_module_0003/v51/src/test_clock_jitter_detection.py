"""Public-port clock contract: +/-1 is acceptable; larger deviations are jitter.

Drive away from clock edges and sample after settling. The prose does not pin
comparison pipeline latency, so require one consistent latency of 0 or 1 cycle
across the entire trace. Never infer the oracle from the candidate's internals.
"""
import random
import cocotb
from cocotb.triggers import Timer

@cocotb.test()
async def clock_public_contract(dut):
    threshold = int(dut.JITTER_THRESHOLD.value)
    dut.clk.value = 0
    dut.system_clk.value = 0
    dut.rst.value = 1

    async def step(level, reset=0):
        dut.system_clk.value = level
        dut.rst.value = reset
        await Timer(2, units='ns')
        dut.clk.value = 1
        await Timer(2, units='ns')
        value = int(dut.jitter_detected.value)
        dut.clk.value = 0
        return value

    assert await step(0, 1) == 0, 'Reset must clear jitter output'
    actual, expected = [], []
    last_edge = None
    cycle = 0

    async def sample(level, edge=False):
        nonlocal cycle, last_edge
        event = 0
        if edge:
            if last_edge is not None:
                event = int(abs((cycle - last_edge) - threshold) > 1)
            last_edge = cycle
        actual.append(await step(level))
        expected.append(event)
        cycle += 1

    await sample(0)
    await sample(1, True)  # First real edge establishes the baseline.
    # Exercise both tolerance boundaries, both rejected boundaries, consecutive
    # abnormal intervals, and randomized intervals. Include early jitter.
    intervals = [threshold + 2, threshold, threshold - 1, threshold + 1,
                 threshold - 2, threshold + 2, threshold + 2]
    intervals += [random.randint(2, threshold + 4) for _ in range(35)]
    for interval in intervals:
        for index in range(1, interval):
            await sample(int(index < max(1, interval // 2)))
        await sample(1, True)
    for _ in range(3):
        await sample(0)
    matches = [delay for delay in (0, 1)
               if actual == ([0] * delay + expected)[:len(actual)]]
    if not matches:
        details = []
        for delay in (0, 1):
            oracle = ([0] * delay + expected)[:len(actual)]
            i = next(i for i, pair in enumerate(zip(actual, oracle)) if pair[0] != pair[1])
            details.append(f'latency={delay}: cycle={i}, actual={actual[i]}, expected={oracle[i]}')
        raise AssertionError('Clock tolerance/pulse contract mismatch: ' + '; '.join(details))
    assert await step(0, 1) == 0, 'Reset during operation must clear jitter output'
    for _ in range(3):
        assert await step(0) == 0, 'Reset must discard previous interval history'
