import cocotb, random
from cocotb.triggers import Timer

@cocotb.test()
async def public_registered_encoder(d):
    d.clk_in.value=0; d.rst_in.value=1
    d.encoder_data_in.value=0; d.encoder_control_in.value=0
    await Timer(2,units='ns')
    assert int(d.encoder_data_out.value)==0, 'asynchronous reset'
    d.rst_in.value=0
    previous=0
    vectors=[(0,0),(0xffffffffffffffff,0),(0x123456789abcdef0,1),(0,255)]
    vectors += [(random.getrandbits(64),0 if i%2 else random.getrandbits(8)) for i in range(100)]
    for data,control in vectors:
        d.encoder_data_in.value=data; d.encoder_control_in.value=control
        await Timer(4,units='ns')
        assert int(d.encoder_data_out.value)==previous, 'output changed before rising edge: required registered latency'
        d.clk_in.value=1
        await Timer(1,units='ns')
        expected=(1<<64)|data if control==0 else (2<<64)
        assert int(d.encoder_data_out.value)==expected, 'registered encoding mismatch'
        previous=expected
        await Timer(4,units='ns'); d.clk_in.value=0
        await Timer(1,units='ns')
    d.rst_in.value=1
    await Timer(1,units='ns')
    assert int(d.encoder_data_out.value)==0, 'async reset must not need a clock edge'
