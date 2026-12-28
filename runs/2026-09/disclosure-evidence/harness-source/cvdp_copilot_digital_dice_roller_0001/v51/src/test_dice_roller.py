"""Dice public-port oracle: asynchronous reset, per-edge rolling, idle hold."""
import random
import cocotb
from cocotb.triggers import Timer

@cocotb.test()
async def dice_scoreboard(dut):
    expected = 0
    cycle = 0
    dut.clk.value = 0
    dut.button.value = 0
    dut.reset_n.value = 1
    await Timer(2, units='ns')

    def check(phase):
        actual = int(dut.dice_value.value)
        assert actual == expected, (f'{phase}: cycle={cycle}, expected dice_value={expected}, actual={actual}')

    async def reset():
        nonlocal expected
        dut.clk.value = 0
        await Timer(2, units='ns')
        dut.reset_n.value = 0
        expected = 0
        await Timer(2, units='ns')
        check('reset asserted without clock edge')
        for _ in range(3):
            dut.button.value = 1
            dut.clk.value = 1
            await Timer(2, units='ns')
            check('reset held during button press')
            dut.clk.value = 0
            await Timer(2, units='ns')
        dut.button.value = 0
        dut.reset_n.value = 1
        await Timer(2, units='ns')
        check('reset released without clock edge')

    async def step(button):
        nonlocal expected, cycle
        dut.clk.value = 0
        dut.button.value = button
        await Timer(2, units='ns')
        check('before rising edge')
        dut.clk.value = 1
        cycle += 1
        if button:
            expected = 1 if expected == 0 or expected == 6 else expected + 1
        await Timer(2, units='ns')
        check('after rising edge')
        dut.clk.value = 0
        await Timer(2, units='ns')
        check('after falling edge')

    await reset()
    for button in [0]*3 + [1]*19 + [0]*7 + [1,0]*8:
        await step(button)
    # Reset after a nonzero roll checks asynchronous clearing, not just startup.
    await reset()
    for _ in range(160):
        await step(random.randrange(2))
    await reset()
    for button in [0,0,1,0]:
        await step(button)
