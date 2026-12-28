
from cocotb.triggers import FallingEdge, RisingEdge, Timer
import random

async def reset_dut(rst_n, dut):
    # Restart Interface
    await FallingEdge(dut.clk)
    rst_n.value = 0
    await FallingEdge(dut.clk)
    rst_n.value = 1
    await FallingEdge(dut.clk)
    rst_n._log.debug("Reset complete")

async def enable_dut(enable, duration_ns = 10):
    # Restart Interface
    enable.value = 0
    await Timer(duration_ns, units="ns")
    enable.value = 1
    await Timer(duration_ns, units='ns')
    enable._log.debug("enable complete")


async def dut_init(dut):
    for name in ['clk', 'rst', 's_axis_tdata_1', 's_axis_tvalid_1', 's_axis_tlast_1', 's_axis_tdata_2', 's_axis_tvalid_2', 's_axis_tlast_2', 's_axis_tdata_3', 's_axis_tvalid_3', 's_axis_tlast_3', 'm_axis_tready']:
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

async def int_to_unsigned_binary(value, bit_width):
 mask = (1 << bit_width) - 1
 unsigned_value = value & mask
 return f"{unsigned_value:0{bit_width}b}"

