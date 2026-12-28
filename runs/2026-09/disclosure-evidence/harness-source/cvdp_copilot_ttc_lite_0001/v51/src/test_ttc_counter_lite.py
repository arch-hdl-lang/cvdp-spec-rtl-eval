import cocotb
from cocotb.triggers import Timer

@cocotb.test()
async def public_ttc(d):
    d.clk.value=0; d.reset.value=1; d.axi_addr.value=0; d.axi_wdata.value=0
    d.axi_write_en.value=0; d.axi_read_en.value=0
    async def cycle():
        await Timer(4,units='ns'); d.clk.value=1
        await Timer(1,units='ns')
        result=int(d.axi_rdata.value) if int(d.axi_read_en.value) else 0
        await Timer(4,units='ns'); d.clk.value=0
        await Timer(1,units='ns')
        return result
    async def write(addr,value):
        d.axi_addr.value=addr; d.axi_wdata.value=value; d.axi_write_en.value=1
        await cycle(); d.axi_write_en.value=0
    async def read(addr):
        d.axi_addr.value=addr; d.axi_read_en.value=1
        value=await cycle()  # sample while enabled, at a settled rising edge
        d.axi_read_en.value=0
        return value
    await cycle(); d.reset.value=0
    for addr in range(5): assert await read(addr)==0, f'reset register {addr}'
    await write(1,20); assert await read(1)==20,'match readback'
    await write(2,10); assert await read(2)==10,'reload readback'
    await write(3,5) # enabled, noninterval, interrupt enabled
    assert await read(3)==5,'control readback'
    counts=[await read(0) for _ in range(30)]
    assert 0<=counts[0]<=3, f'counter start {counts}'
    assert all(y==min(x+1,20) for x,y in zip(counts,counts[1:])), f'noninterval count sequence {counts}'
    assert counts[-1]==20 and int(d.interrupt.value)==1,'match must hold and interrupt'
    assert await read(4)==1,'interrupt status'
    # Disable before clearing so a live match cannot legitimately reassert.
    await write(3,0); await write(4,0)
    assert int(d.interrupt.value)==0,'interrupt clear'
    assert await read(4)==0,'cleared status readback'
    assert await read(0)==20,'disabled counter holds'
    await write(3,7)
    for _ in range(30): await cycle()
    counts=[await read(0) for _ in range(40)]
    assert all(10<=x<=20 for x in counts), f'interval bounds {counts}'
    assert 10 in counts and len(set(counts))>=10, f'interval reload/progression {counts}'
    assert int(d.interrupt.value)==1,'interval interrupt'
    await write(3,0); await write(4,0)
    assert int(d.interrupt.value)==0,'interval interrupt clear'
    d.reset.value=1; await cycle(); d.reset.value=0
    for addr in range(5): assert await read(addr)==0,f'reset after active use {addr}'
