# Retain the original explicit positive-edge handoff deadline test.
# Add pulse-integrity checks; a clean pulse alone is not sufficient.
import cocotb
from cocotb.triggers import  Timer, RisingEdge, FallingEdge
from cocotb.clock import Clock
import harness_library as util
import random

@cocotb.test()
async def test_glitch_free_mux(dut):
    # Generate two random period clock signals
    clk1_period = random.randint(5, 20) # CLK1 with random clk period 
    await cocotb.start(util.phase_shifted_clock(dut.clk1, clk1_period, 0, "ns"))
    dut._log.info(f"clk1 STARTED, period: {clk1_period}, phase: 0")

    clk2_period = random.randint(1, 10) * clk1_period # clk2 is sync to clk1
    clk2_phase = random.randint(0, clk2_period//2)
    await cocotb.start(util.phase_shifted_clock(dut.clk2,clk2_period,clk2_phase, "ns"))
    dut._log.info(f"clk2 STARTED, period: {clk2_period}, phase: {clk2_phase}")

    # DUT RESET 
    dut.rst_n.value = 0 
    await Timer(random.randint(1, 30), units="ns") # Assert reset for random time 
    dut.rst_n.value = 1
    dut._log.info(f"DUT IS OUT OF RESET") 
    
    # Excercise sel signal with random assertion/deassertion time
    dut.sel.value = 0 ; 
    await Timer(20, units="ns")


    # Randomly choose which clk sel will be driven by.
    sel_sync_clock = util.random_clock_select(dut)
    #cocotb.start_soon(util.verification_check(dut))
    for i in range(50):
        await RisingEdge(sel_sync_clock)
        await FallingEdge(sel_sync_clock)
        dut.sel.value = ~ dut.sel.value
        
        # After sel change
        # 1. Wait one clock cycle to avoid glitches 
        # 2. Start the second clock on the next posedge, meanwhile clkout should be zero
        await util.check_glitch_free_transition(dut)
        

        sel_time =  random.randint(50, 500)
        for _ in range (sel_time):
            if  dut.sel.value == 0 :
                assert dut.clkout.value == dut.clk1.value, f"clkout isn't follwing clk1"
            else:
                assert dut.clkout.value == dut.clk2.value, f"clkout isn't follwing clk2"
            await Timer(1, units="ns")




import cocotb, random
from cocotb.triggers import Timer

@cocotb.test()
async def public_clock_pulses(d):
    # Integer-multiple clock periods and fixed phase satisfy synchronous clocks.
    h1=10; h2=20; phase=random.randrange(1,10)
    d.clk1.value=0; d.clk2.value=0; d.sel.value=0; d.rst_n.value=0
    prev=0; prev_inputs=[0,0]; rise=None; source_width=None
    # Select changes only on clk1 falling edges; include clk2 high phases.
    changes={200:1,600:0,1000:1,1400:0,1800:1,2200:0}
    sel=0; changed=40
    for t in range(2600):
        c1=(t//h1)%2
        c2=((t-phase)//h2)%2 if t>=phase else 0
        d.clk1.value=c1; d.clk2.value=c2
        if t==40: d.rst_n.value=1
        if t in changes:
            assert c1==0 and prev_inputs[0]==1
            sel=changes[t]; d.sel.value=sel; changed=t
        await Timer(1,units='ns') # settled before observation
        out=int(d.clkout.value)
        if t<40: assert out==0,'asynchronous reset clock output'
        else:
            if out and not prev:
                widths=[]
                if c1 and not prev_inputs[0]: widths.append(h1)
                if c2 and not prev_inputs[1]: widths.append(h2)
                assert widths, f'output rising edge without source rising edge at {t}'
                rise=t; source_width=widths
            if prev and not out:
                assert rise is not None and t-rise in source_width, f'truncated/extended high pulse at {t}, width {t-rise if rise is not None else None}, expected {source_width}'
            # Conservative bounded settling avoids inventing an exact handoff
            # latency where prose and waveform are not a complete timing oracle.
            if t-changed>6*(2*h2):
                assert out==[c1,c2][sel],f'selected clock not followed at {t}'
        prev=out; prev_inputs=[c1,c2]
    d.rst_n.value=0
    await Timer(1,units='ns')
    assert int(d.clkout.value)==0,'asynchronous reset at end'
