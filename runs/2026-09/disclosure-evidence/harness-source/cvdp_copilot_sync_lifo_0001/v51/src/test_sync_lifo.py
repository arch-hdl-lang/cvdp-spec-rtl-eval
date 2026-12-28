import cocotb, random
from cocotb.triggers import Timer

@cocotb.test()
async def public_lifo(d):
    width=len(d.data_in); depth=1<<int(d.ADDR_WIDTH.value)
    d.clock.value=0; d.reset.value=1; d.write_en.value=0; d.read_en.value=0; d.data_in.value=0
    async def edge():
        await Timer(4,units='ns'); d.clock.value=1
        await Timer(1,units='ns')
    async def fall():
        await Timer(4,units='ns'); d.clock.value=0
        await Timer(1,units='ns')
    await edge()
    assert int(d.data_out.value)==0 and int(d.empty.value)==1 and int(d.full.value)==0, 'reset outputs'
    await fall(); d.reset.value=0
    stack=[]; last=0
    async def operation(write,read,data=0):
        nonlocal last
        d.write_en.value=write; d.read_en.value=read; d.data_in.value=data
        if write and len(stack)<depth: stack.append(data)
        if read and stack: last=stack.pop()
        await edge()
        assert int(d.empty.value)==int(not stack), 'empty flag'
        assert int(d.full.value)==int(len(stack)==depth), 'full flag'
        if read: assert int(d.data_out.value)==last, f'pop/underflow expected {last}, got {int(d.data_out.value)}'
        await fall()
    # No simultaneous read/write: priority is unspecified.
    for _ in range(depth+3): await operation(1,0,random.getrandbits(width))
    for _ in range(depth+3): await operation(0,1)
    for _ in range(100):
        write=random.randrange(2)
        await operation(write,1-write,random.getrandbits(width))
    d.write_en.value=0; d.read_en.value=0; d.reset.value=1
    await edge()
    assert int(d.data_out.value)==0 and int(d.empty.value)==1, 'reset must discard occupied stack'
    await fall(); d.reset.value=0; stack=[]; last=0
    await operation(0,1)
    for n in [3,5,7]: await operation(1,0,n)
    for _ in range(4): await operation(0,1)
