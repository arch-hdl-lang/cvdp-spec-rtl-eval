import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer, ReadOnly
import random

@cocotb.test()
async def test_restoring_division(dut):
    width = int(dut.WIDTH.value)
    cycles = width if width & (width-1) == 0 else width+1
    dut.clk.value = 0
    dut.rst.value = 1
    dut.start.value = 0
    dut.dividend.value = 0
    dut.divisor.value = 0
    cocotb.start_soon(Clock(dut.clk,10,units="ns").start())

    async def reset():
        await FallingEdge(dut.clk)
        await Timer(1,units="ns")
        dut.rst.value = 0
        await Timer(1,units="ns")
        await ReadOnly()
        assert int(dut.quotient.value)==0, "ASYNC RESET: quotient must clear before the next clock edge"
        assert int(dut.remainder.value)==0, "ASYNC RESET: remainder must clear before the next clock edge"
        assert int(dut.valid.value)==0, "ASYNC RESET: valid must clear before the next clock edge"
        await FallingEdge(dut.clk)
        dut.rst.value = 1

    await reset()
    # Force nonzero quotient and remainder before the mid-run async reset.
    cases=[((1<<width)-1,2)] + [(random.randint(width,(1<<width)-1),random.randint(1,width)) for _ in range(24)]
    for idx,(dividend,divisor) in enumerate(cases):
        await FallingEdge(dut.clk)
        dut.dividend.value=dividend
        dut.divisor.value=divisor
        dut.start.value=1
        await RisingEdge(dut.clk)
        await ReadOnly()
        assert int(dut.valid.value)==0, "VALID: asserted on request edge"
        await FallingEdge(dut.clk)
        dut.start.value=0
        for elapsed in range(1,cycles+1):
            await RisingEdge(dut.clk)
            await ReadOnly()
            expected=int(elapsed==cycles)
            assert int(dut.valid.value)==expected, f"TIMING: WIDTH={width}, cycle={elapsed}, expected valid={expected}"
        assert int(dut.quotient.value)==dividend//divisor, "QUOTIENT mismatch"
        assert int(dut.remainder.value)==dividend%divisor, "REMAINDER mismatch"
        await RisingEdge(dut.clk)
        await ReadOnly()
        assert int(dut.valid.value)==0, "VALID: must deassert after one cycle"
        if idx==0:
            await reset()
