"""Public-port vending contract; no assumptions about internal state names.

Inputs change while clk is low, outputs are sampled after settling, data is
checked with its valid pulse, and change must follow dispense by one cycle.
"""
import random
import cocotb
from cocotb.triggers import Timer

OUTPUTS = ('dispense_item', 'return_change', 'item_price', 'change_amount',
           'dispense_item_id', 'error', 'return_money')
PULSES = ('dispense_item', 'return_change', 'error', 'return_money')
PRICES = {1: 5, 2: 10, 3: 15, 4: 20}

@cocotb.test()
async def vending_public_contract(dut):
    dut.clk.value = 0
    previous = {name: 0 for name in PULSES}

    def outputs():
        return {name: int(getattr(dut, name).value) for name in OUTPUTS}

    async def tick(**values):
        nonlocal previous
        for name, value in values.items():
            getattr(dut, name).value = value
        await Timer(2, units='ns')
        dut.clk.value = 1
        await Timer(2, units='ns')
        current = outputs()
        dut.clk.value = 0
        for name in PULSES:
            assert not (current[name] and previous[name]), f'{name} must be a one-cycle pulse'
        previous = current
        return current

    async def reset():
        nonlocal previous
        dut.clk.value = 0
        for name in ('item_button', 'item_selected', 'coin_input', 'cancel'):
            getattr(dut, name).value = 0
        dut.rst.value = 1
        await Timer(2, units='ns')
        assert all(value == 0 for value in outputs().values()), 'Async reset must clear outputs without a clock edge'
        dut.rst.value = 0
        previous = {name: 0 for name in PULSES}
        await tick()

    async def choose(item, held=False):
        # Preserve stale item_selected from the previous transaction during the
        # button edge. The spec requires entering ItemSelection and waiting.
        await tick(item_button=1)
        value = await tick(item_button=int(held), item_selected=item)
        assert value['item_price'] == PRICES[item], f'New selection {item} must set price {PRICES[item]}, got {value["item_price"]}'
        assert not any(value[name] for name in PULSES), 'Selection alone must not dispense or refund'

    async def purchase(item, coins, held=False):
        await choose(item, held)
        total = 0
        tail = []
        for coin in coins:
            assert total < PRICES[item], 'Test must stop inserting after payment is sufficient'
            total += coin
            pair = [await tick(coin_input=coin), await tick(coin_input=0)]
            if total < PRICES[item]:
                assert not any(v[name] for v in pair for name in PULSES), 'Insufficient valid payment must not produce status pulses'
            else:
                tail.extend(pair)
        assert total >= PRICES[item]
        for _ in range(4):
            tail.append(await tick())
        hits = [i for i,v in enumerate(tail) if v['dispense_item']]
        assert len(hits) == 1 and hits[0] in (0,1), f'Expected one dispense pulse on payment completion or next FSM cycle; observed {hits}'
        i = hits[0]
        assert tail[i]['dispense_item_id'] == item, 'Item ID must match on the dispense pulse'
        assert all(v['error'] == v['return_money'] == 0 for v in tail), 'Valid purchase must not error or refund'
        change = total - PRICES[item]
        changes = [j for j,v in enumerate(tail) if v['return_change']]
        assert changes == ([i+1] if change else []), f'Change must follow dispense by exactly one cycle: dispense={i}, change={changes}'
        if change:
            assert tail[i+1]['change_amount'] == change, f'Expected change {change}'

    await reset()
    # Exact payment, overpayment, and sequential purchases retaining prior ID.
    for item, coins in [(1,[5]), (2,[10]), (3,[10,10]), (4,[10,10])]:
        await purchase(item, coins)
    for _ in range(10):
        item = random.randint(1,4)
        coins=[]
        while sum(coins) < PRICES[item]:
            coins.append(random.choice([1,2,5,10]))
        await purchase(item,coins)

    for paid in (False, True):
        await reset()
        await choose(4)
        if paid:
            await tick(coin_input=2)
            await tick(coin_input=0)
        first = await tick(cancel=1)
        second = await tick()  # held cancel must not retrigger
        assert first['error'] == 1 and first['dispense_item'] == 0, 'Cancellation must pulse error'
        assert second['return_money'] == int(paid), 'Cancellation refunds only accumulated money'
        for _ in range(3):
            v=await tick()
            assert not any(v[name] for name in PULSES), 'Held cancel must not generate additional pulses'
        await tick(cancel=0)

    for invalid in (5,6,7):
        await reset()
        await tick(item_button=1)
        v=await tick(item_button=0,item_selected=invalid)
        assert v['error'] == 1 and v['dispense_item'] == 0, f'Invalid item {invalid} must immediately pulse error'
        v=await tick()
        assert v['error'] == 0, 'Invalid-selection error must clear next cycle'
        # Remove the invalid selection before starting another transaction.
        await tick(item_selected=0)

    for invalid_coin in (3,7,15):
        await reset()
        await choose(4)
        await tick(coin_input=1)
        await tick(coin_input=0)
        v=await tick(coin_input=invalid_coin)
        assert v['error'] == v['return_money'] == 1, 'Invalid coin must pulse error and refund together'
        v=await tick(coin_input=0)
        assert not any(v[name] for name in PULSES), 'Invalid-coin status must clear next cycle'

    for with_button in (False,True):
        await reset()
        if with_button:
            await tick(item_button=1)
            await tick(item_button=0,item_selected=0)
        v=await tick(coin_input=5)
        assert v['error'] == 1 and v['dispense_item'] == 0, 'Coin without a valid selection must pulse error'
        v=await tick(coin_input=0)
        assert v['return_money'] == 1 and v['error'] == 0, 'Unselected coin must be refunded in the following cycle'
        v=await tick()
        assert v['return_money'] == 0, 'Refund must be a single-cycle pulse'

    await reset()
    await purchase(1,[5],held=True)
    v=await tick(coin_input=5)
    assert v['error'] == 1 and v['dispense_item'] == 0, 'Held item button must not start another purchase'
    await tick(coin_input=0,item_button=0)
    await reset()
    await choose(4)
    await tick(coin_input=2)
    await reset()  # Async reset during payment cancels all accumulated state.
    await purchase(4,[10,10])
    dut._log.info('Public vending contract passed')
