"""Coordinator-only public-interface test derived from the supplied stopwatch spec.

No implementation-visible pulse/divider names. Controls change while clk is low;
outputs are sampled after settling. All comparisons use enabled input-clock counts.
This replaces a reference test and is a separately versioned diagnostic protocol.
"""
import random
import cocotb
from cocotb.triggers import Timer

@cocotb.test(timeout_time=10000000000000, timeout_unit='ns')
async def stopwatch_public_contract(dut):
    frequency = int(dut.CLK_FREQ.value)
    half_period = max(1, round(1_000_000_000 / (2 * frequency)))
    enabled_ticks = 0
    dut.clk.value = 0
    dut.reset.value = 0
    dut.start_stop.value = 0

    def displayed():
        return (int(dut.hour.value), int(dut.minutes.value), int(dut.seconds.value))

    def expected():
        seconds = min(enabled_ticks // frequency, 3600)
        return (seconds // 3600, (seconds // 60) % 60, seconds % 60)

    async def reset():
        nonlocal enabled_ticks
        dut.reset.value = 1
        await Timer(1, units='ns')  # Verify asynchronous reset with no clock edge.
        enabled_ticks = 0
        assert displayed() == (0, 0, 0), 'Asynchronous reset must clear all outputs'
        dut.reset.value = 0
        await Timer(1, units='ns')

    async def cycles(count, running):
        nonlocal enabled_ticks
        dut.start_stop.value = int(running)
        for _ in range(count):
            await Timer(half_period, units='ns')
            dut.clk.value = 1
            await Timer(half_period, units='ns')
            if running:
                enabled_ticks += 1
            assert displayed() == expected(), (
                f'After {enabled_ticks} enabled clocks at CLK_FREQ={frequency}: '
                f'expected {expected()}, got {displayed()} (running={running})')
            dut.clk.value = 0

    await reset()
    await cycles(2 * frequency, False)
    # Pause and resume at several partial-second positions, preserving progress.
    for _ in range(8):
        await cycles(random.randint(1, frequency - 1), True)
        await cycles(random.randint(1, 2 * frequency), False)
    # Reach minute rollover, then pause with both minutes and seconds nonzero.
    await cycles(65 * frequency - enabled_ticks, True)
    await cycles(3 * frequency, False)
    # Full hour, exact saturation, then hold while both running and paused.
    await cycles(3600 * frequency - enabled_ticks, True)
    await cycles(3 * frequency, True)
    await cycles(2 * frequency, False)
    await reset()
    await cycles(frequency + frequency // 2, True)
    await reset()  # Reset also discards partial divider progress.
    await cycles(frequency - 1, True)
    await cycles(2 * frequency, False)
    await cycles(1, True)
    dut._log.info('Public stopwatch contract passed: divider, pause, rollover, saturation, async reset')
