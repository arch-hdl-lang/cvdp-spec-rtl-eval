import cocotb, random
from cocotb.triggers import Timer

@cocotb.test()
async def public_convolution(d):
    d.clk.value=0; d.rst.value=1; d.data_in.value=0
    await Timer(2,units='ns')
    assert (int(d.encoded_bit1.value),int(d.encoded_bit2.value))==(0,0), 'reset outputs'
    for round in range(2):
        d.rst.value=0; history=[0,0]
        for bit in [1,0,1,1,0,0]+[random.randrange(2) for _ in range(100)]:
            d.data_in.value=bit
            await Timer(4,units='ns'); d.clk.value=1
            await Timer(1,units='ns')
            expected=(bit^history[0]^history[1],bit^history[1])
            assert (int(d.encoded_bit1.value),int(d.encoded_bit2.value))==expected, 'encoding/history mismatch'
            history=[bit,history[0]]
            await Timer(4,units='ns'); d.clk.value=0
            await Timer(1,units='ns')
        d.rst.value=1
        await Timer(1,units='ns')
        assert (int(d.encoded_bit1.value),int(d.encoded_bit2.value))==(0,0), 'async reset outputs'
