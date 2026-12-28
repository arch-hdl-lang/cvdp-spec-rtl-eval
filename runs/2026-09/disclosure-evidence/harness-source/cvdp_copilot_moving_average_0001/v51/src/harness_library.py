
from cocotb.triggers import FallingEdge, RisingEdge, Timer
import random

async def reset_dut(reset, duration_ns = 10):
    # Restart Interface
    reset.value = 1
    await Timer(duration_ns, units="ns")
    reset.value = 0
    await Timer(duration_ns, units='ns')
    reset._log.debug("Reset complete")

async def enable_dut(enable, duration_ns = 10):
    # Restart Interface
    enable.value = 0
    await Timer(duration_ns, units="ns")
    enable.value = 1
    await Timer(duration_ns, units='ns')
    enable._log.debug("enable complete")


async def dut_init(dut):
    for name in ['clk', 'reset', 'data_in']:
        getattr(dut, name).value = 0

async def calculate_moving_average(data_queue, current_sum, new_data, window):
    if len(data_queue) < window:
        data_queue.append(new_data)
        current_sum += new_data
    else:
        oldest_data = data_queue.pop(0)
        current_sum += new_data - oldest_data
        data_queue.append(new_data)

    expected_avg = current_sum // window
    
    return expected_avg, current_sum

