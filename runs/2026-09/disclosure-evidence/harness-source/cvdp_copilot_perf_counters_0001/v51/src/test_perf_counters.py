"""Public-port counter oracle; drive and sample away from active clock edges."""
import random
import cocotb
from cocotb.triggers import Timer

@cocotb.test()
async def counter_scoreboard(dut):
    mask = (1 << len(dut.p_count_o)) - 1
    count = 0
    cycles = 0
    dut.clk.value = 0
    dut.reset.value = 0
    dut.sw_req_i.value = 0
    dut.cpu_trig_i.value = 0

    def check(req, phase):
        expected = count if req else 0
        actual = int(dut.p_count_o.value)
        assert actual == expected, (f'{phase}: cycle={cycles}, request={req}, '
                                    f'expected count output={expected}, actual={actual}')

    async def reset():
        nonlocal count
        dut.clk.value = 0
        dut.reset.value = 1
        await Timer(1, units='ns')
        count = 0
        check(int(dut.sw_req_i.value), 'asynchronous reset, no clock edge')
        dut.reset.value = 0
        await Timer(1, units='ns')

    async def step(trigger, request):
        nonlocal count, cycles
        dut.clk.value = 0
        dut.cpu_trig_i.value = trigger
        dut.sw_req_i.value = request
        await Timer(2, units='ns')
        check(request, 'before read/clear edge')
        dut.clk.value = 1
        count = trigger if request else (count + trigger) & mask
        cycles += 1
        await Timer(2, units='ns')
        check(request, 'after settled clock edge')
        dut.clk.value = 0
        await Timer(1, units='ns')

    await reset()
    # Preserve accumulated events across idle gaps, then read without a trigger.
    for trigger in (1, 0, 1, 1, 0, 0):
        await step(trigger, 0)
    await step(0, 1)
    await step(0, 0)
    # Overlapping trigger/read, held requests, and immediate output gating.
    for trigger, request in ((1,0),(1,0),(1,1),(1,1),(0,1),(0,0)):
        await step(trigger, request)
    # Read actual internal accumulation through the public output after wraparound.
    await reset()
    for _ in range(mask + 1):
        await step(1, 0)
    await step(0, 1)
    for _ in range(mask + 4):
        await step(1, 0)
    await step(0, 1)
    for _ in range(300):
        await step(random.randrange(2), int(random.random() < 0.2))
        if random.random() < 0.03:
            await reset()
