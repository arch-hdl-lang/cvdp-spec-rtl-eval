//! ---
//! spec_md: doc/specs/sync_lifo.md
//! tags: [lifo, stack, sync]
//! ---
//!
//! Synchronous parameterizable LIFO (stack). Push (write_en) and pop (read_en)
//! are sampled on the rising edge of clock. Memory cleared on synchronous reset.
/// Synchronous LIFO (stack). Push to top when write_en asserted (if not full);
/// pop from top when read_en asserted (if not empty). Reset clears stack and
/// output.
module sync_lifo #(
  parameter int DATA_WIDTH = 8,
  parameter int ADDR_WIDTH = 3,
  localparam int DEPTH = 1 << ADDR_WIDTH,
  localparam int PTR_W = ADDR_WIDTH + 1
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

  logic [PTR_W-1:0] depth_u;
  logic is_empty;
  logic is_full;
  logic do_read;
  logic do_write;
  logic [ADDR_WIDTH-1:0] read_idx;
  logic [ADDR_WIDTH-1:0] write_idx;
  logic [PTR_W-1:0] sp_next;
  // make regs reset to zero by default on the synchronous reset
  // storage and pointer
  logic [PTR_W-1:0] sp;
  logic [DEPTH-1:0] [DATA_WIDTH-1:0] mem;
  // combinational helpers (typed)
  assign depth_u = PTR_W'($unsigned(DEPTH));
  assign is_empty = sp == 0;
  assign is_full = sp == depth_u;
  assign do_read = read_en && !is_empty;
  assign do_write = write_en && !is_full;
  // index calculations (trusted safe when do_read/do_write guards hold)
  assign read_idx = ADDR_WIDTH'(sp - 1);
  assign write_idx = ADDR_WIDTH'(sp);
  assign sp_next = do_read && !do_write ? PTR_W'(sp - 1) : do_write && !do_read ? PTR_W'(sp + 1) : sp;
  assign empty = is_empty;
  assign full = is_full;
  always_ff @(posedge clock) begin
    if (reset) begin
      data_out <= 0;
      for (int __ri0 = 0; __ri0 < DEPTH; __ri0++) begin
        mem[__ri0] <= 0;
      end
      sp <= 0;
    end else begin
      // update pointer
      sp <= sp_next;
      // write uses old sp (push to next free slot)
      if (do_write) begin
        mem[write_idx] <= data_in;
      end
      // read returns top element (old sp - 1)
      if (do_read) begin
        data_out <= mem[read_idx];
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clock) disable iff (reset) ((do_write) |-> (int'(write_idx) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_0");
  _auto_bound_vec_1: assert property (@(posedge clock) disable iff (reset) ((do_read) |-> (int'(read_idx) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_1");
  // synopsys translate_on

endmodule

