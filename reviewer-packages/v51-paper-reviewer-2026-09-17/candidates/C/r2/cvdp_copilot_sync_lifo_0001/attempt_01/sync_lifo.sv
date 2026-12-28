module sync_lifo #(
  parameter int DATA_WIDTH = 8,
  parameter int ADDR_WIDTH = 3,
  localparam int DEPTH = 1 << ADDR_WIDTH,
  localparam int PTR_W = $clog2(DEPTH + 1)
) (
  input logic clock,
  input logic reset,
  input logic write_en,
  input logic read_en,
  input logic [DATA_WIDTH-1:0] data_in,
  output logic empty,
  output logic full,
  output logic [DATA_WIDTH-1:0] data_out
);

  logic can_push;
  logic can_pop;
  logic [PTR_W-1:0] one;
  logic [PTR_W-1:0] zero;
  logic [PTR_W-1:0] depth_val;
  // storage and pointer
  logic [PTR_W-1:0] sp;
  logic [DEPTH-1:0] [DATA_WIDTH-1:0] mem;
  // status flags (combinational)
  assign empty = sp == 0;
  assign full = sp == depth_val;
  // qualified enables: only act when not full/empty respectively
  assign can_push = write_en && !full;
  assign can_pop = read_en && !empty;
  // typed constants sized to pointer width to avoid width-expansion warnings
  assign one = 1;
  assign zero = 0;
  // compute typed depth at pointer width to avoid widening/truncation
  assign depth_val = one << ADDR_WIDTH;
  always_ff @(posedge clock) begin
    if (reset) begin
      data_out <= 0;
      for (int __ri0 = 0; __ri0 < DEPTH; __ri0++) begin
        mem[__ri0] <= 0;
      end
      sp <= 0;
    end else begin
      // read the current top (pre-update) when a pop is requested
      if (can_pop) begin
        // index is sp - 1 (safe because can_pop => sp > 0)
        data_out <= mem[PTR_W'(sp - one)];
      end
      // write new item to the current top position when pushing
      if (can_push) begin
        mem[sp] <= data_in;
      end
      // update stack pointer: increment for push, decrement for pop
      sp <= ((PTR_W > $bits(can_push ? one : zero) ? PTR_W : $bits(can_push ? one : zero)) > $bits(can_pop ? one : zero) ? (PTR_W > $bits(can_push ? one : zero) ? PTR_W : $bits(can_push ? one : zero)) : $bits(can_pop ? one : zero))'(((PTR_W > $bits(can_push ? one : zero) ? PTR_W : $bits(can_push ? one : zero))'(sp + (can_push ? one : zero))) - (can_pop ? one : zero));
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clock) disable iff (reset) ((can_pop) |-> (int'(PTR_W'(sp - one)) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_0");
  _auto_bound_vec_1: assert property (@(posedge clock) disable iff (reset) ((can_push) |-> (int'(sp) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_1");
  // synopsys translate_on

endmodule

