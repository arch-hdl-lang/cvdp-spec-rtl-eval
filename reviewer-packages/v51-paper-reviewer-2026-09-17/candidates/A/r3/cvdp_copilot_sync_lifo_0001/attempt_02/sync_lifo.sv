//! ---
//! spec_md: doc/specs/sync_lifo.md
//! tags: [lifo, stack, sync]
//! ---
//! Synchronous LIFO (stack) with parameterizable data width and depth.
/// Synchronous LIFO (last-in, first-out) memory.
///
/// Push when write_en is asserted and the stack is not full; pop when read_en
/// is asserted and the stack is not empty. Synchronous reset clears stack and
/// output.
module sync_lifo #(
  parameter int DATA_WIDTH = 8,
  parameter int ADDR_WIDTH = 3,
  localparam int DEPTH = 1 << ADDR_WIDTH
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

  logic [ADDR_WIDTH + 1-1:0] depth_val;
  logic not_empty;
  logic not_full;
  logic do_read;
  logic do_write;
  logic [ADDR_WIDTH-1:0] top_idx_expr;
  logic [ADDR_WIDTH-1:0] wr_idx_expr;
  // synchronous active-high reset (named reset per spec)
  // stack pointer: needs one extra bit to represent depth (0..DEPTH)
  logic [ADDR_WIDTH + 1-1:0] sp;
  // memory array, cleared on reset
  logic [DEPTH-1:0] [DATA_WIDTH-1:0] mem;
  // typed depth for width-consistent compares
  assign depth_val = (ADDR_WIDTH + 1)'(DEPTH);
  // combinational helpers
  assign not_empty = sp != 0;
  assign not_full = sp != depth_val;
  assign do_read = read_en && not_empty;
  assign do_write = write_en && not_full;
  // precomputed indices (sample previous-pointer values for the cycle)
  assign top_idx_expr = ADDR_WIDTH'(((ADDR_WIDTH + 1 > 1 ? ADDR_WIDTH + 1 : 1))'(sp - 1));
  assign wr_idx_expr = ADDR_WIDTH'(sp);
  // pop: output the current top (sp-1) and decrement pointer
  // push: write at current pointer and increment
  // simultaneous pop and push: return old top, write new data into that slot,
  // depth unchanged
  // sp unchanged
  // combinational status outputs (drive existing ports)
  assign empty = sp == 0;
  assign full = sp == depth_val;
  always_ff @(posedge clock) begin
    if (reset) begin
      data_out <= 0;
      for (int __ri0 = 0; __ri0 < DEPTH; __ri0++) begin
        mem[__ri0] <= 0;
      end
      sp <= 0;
    end else begin
      if (do_read && !do_write) begin
        data_out <= mem[top_idx_expr];
        sp <= ((ADDR_WIDTH + 1 > 1 ? ADDR_WIDTH + 1 : 1))'(sp - 1);
      end else if (do_write && !do_read) begin
        mem[wr_idx_expr] <= data_in;
        sp <= ((ADDR_WIDTH + 1 > 1 ? ADDR_WIDTH + 1 : 1))'(sp + 1);
      end else if (do_read && do_write) begin
        data_out <= mem[top_idx_expr];
        mem[top_idx_expr] <= data_in;
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clock) disable iff (reset) ((do_read && !do_write) |-> (int'(top_idx_expr) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_0");
  _auto_bound_vec_1: assert property (@(posedge clock) disable iff (reset) (((!(do_read && !do_write)) && (do_write && !do_read)) |-> (int'(wr_idx_expr) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_1");
  _auto_bound_vec_2: assert property (@(posedge clock) disable iff (reset) ((((!(do_read && !do_write)) && (!(do_write && !do_read))) && (do_read && do_write)) |-> (int'(top_idx_expr) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_2");
  // synopsys translate_on

endmodule

