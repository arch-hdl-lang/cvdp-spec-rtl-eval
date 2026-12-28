"""Check every training update using only the declared FSM output ports."""
import random
import cocotb
from cocotb.triggers import Timer

def target(a, b, gate):
    positive = ((a == 1 and b == 1), (a == 1 or b == 1),
                not (a == 1 and b == 1), not (a == 1 or b == 1))[gate]
    return 1 if positive else -1

def signed4(n):
    return ((n + 8) & 15) - 8

@cocotb.test()
async def training_scoreboard(dut):
    dut.clk.value = 0
    dut.rst.value = 1
    dut.start.value = 0
    dut.a.value = 1
    dut.b.value = 1
    dut.gate_select.value = 0

    def state():
        s = int(dut.present_state.value)
        assert 0 <= s <= 10, f'Invalid public FSM state {s}'
        return s

    def weights():
        return tuple(signed4(int(getattr(dut, p).value)) for p in ('w1','w2','bias'))

    async def tick():
        dut.clk.value = 0
        await Timer(2, units='ns')
        expected_state = int(dut.next_state.value)
        dut.clk.value = 1
        await Timer(2, units='ns')
        assert state() == expected_state, f'next_state predicted {expected_state}, present_state became {state()}'
        dut.clk.value = 0
        await Timer(1, units='ns')

    async def batch(gate, samples):
        dut.start.value = 0
        dut.rst.value = 0
        await Timer(1, units='ns')
        assert state() == 0, 'Active-low asynchronous reset must enter state 0 without a clock'
        dut.rst.value = 1
        dut.gate_select.value = gate
        await tick()
        assert weights() == (0,0,0), f'Weights not initialized: {weights()}'
        dut.start.value = 1
        expected = (0,0,0)
        for index, (a,b) in enumerate(samples):
            for _ in range(20):
                if state() == 1:
                    break
                await tick()
                assert weights() == expected, f'Unexpected update before sample {index}: expected={expected}, actual={weights()}'
            else:
                raise AssertionError(f'FSM did not reach capture state 1 for sample {index}')
            dut.a.value = a & 15
            dut.b.value = b & 15
            await tick()  # Capture on the edge whose previous state was 1.
            for _ in range(20):
                assert weights() == expected, f'Early update for sample {index}: expected={expected}, actual={weights()}'
                if state() == 8:
                    break
                await tick()
            else:
                raise AssertionError(f'FSM did not reach update state 8 for sample {index}')
            t = target(a,b,gate)
            expected = tuple(signed4(x+d) for x,d in zip(expected,(a*t,b*t,t)))
            await tick()  # State 8 performs the update.
            assert weights() == expected, (f'gate={gate}, sample={index}, a={a}, b={b}: '
                                          f'expected weights/bias={expected}, actual={weights()}')
        # Four iterations must lead to state 10, not a fifth capture/update.
        for _ in range(20):
            if state() == 10:
                break
            assert state() != 1, 'FSM started a fifth sample instead of completing four iterations'
            await tick()
        else:
            raise AssertionError('FSM did not complete the training batch')

    patterns = [(1,1),(1,-1),(-1,1),(-1,-1)]
    for gate in range(4):
        await batch(gate, patterns)
        for pair in patterns:
            await batch(gate, [pair]*4)  # Identical samples must each update weights.
    for _ in range(16):
        await batch(random.randrange(4), [random.choice(patterns) for _ in range(4)])
