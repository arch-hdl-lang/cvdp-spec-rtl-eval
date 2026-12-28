
from cocotb.triggers import FallingEdge, RisingEdge, Timer
import random

async def reset_dut(rst, duration_ns = 20):
    # Restart Interface
    rst.value = 0
    await Timer(duration_ns, units="ns")
    rst.value = 1
    await Timer(duration_ns, units="ns")
    rst.value = 0
    await Timer(duration_ns, units='ns')
    rst._log.debug("Reset complete")


async def dut_init(dut):
    for name in ['clk', 'system_clk', 'rst']:
        getattr(dut, name).value = 0
