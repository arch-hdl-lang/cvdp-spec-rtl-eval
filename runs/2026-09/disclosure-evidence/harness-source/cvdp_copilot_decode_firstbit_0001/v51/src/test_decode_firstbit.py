import cocotb, random
from cocotb.triggers import Timer

@cocotb.test()
async def public_decoder(d):
    d.Clk.value=0; d.Rst.value=1; d.In_Valid.value=0; d.In_Data.value=0
    async def tick():
        await Timer(4,units='ns'); d.Clk.value=1
        await Timer(1,units='ns')
        result=(int(d.Out_Valid.value),int(d.Out_Found.value),int(d.Out_FirstBit.value))
        await Timer(4,units='ns'); d.Clk.value=0
        await Timer(1,units='ns')
        return result
    await Timer(1,units='ns')
    assert (int(d.Out_Valid.value),int(d.Out_Found.value),int(d.Out_FirstBit.value))==(0,0,0),'async reset'
    await tick(); d.Rst.value=0
    # Spec's latency formula is ambiguous. Preserve its valid-driven functional
    # contract, but bound waiting and record latency; do not accept stale/extra valid.
    latencies=[]
    for data in [0,1,2,0x80000000,0xffffffff]+[random.getrandbits(len(d.In_Data)) for _ in range(80)]:
        d.In_Data.value=data; d.In_Valid.value=1
        seen=[]
        for cycle in range(10):
            valid,found,index=await tick()
            if valid:
                expected_index=(data & -data).bit_length()-1 if data else 0
                assert (found,index)==(int(data!=0),expected_index), 'valid-associated decode mismatch'
                seen.append(cycle+1)
            d.In_Valid.value=0
            # Drive different invalid data to detect validity/data misalignment.
            d.In_Data.value=(~data)&((1<<len(d.In_Data))-1)
        assert len(seen)==1, f'one accepted input must produce one output, observed cycles {seen}'
        latencies+=seen
    assert len(set(latencies))==1, f'fixed configuration must have stable latency: {latencies}'
    d._log.info('OBSERVED_LATENCY_EDGES=%d',latencies[0])
