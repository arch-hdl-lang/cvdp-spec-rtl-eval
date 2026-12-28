//! ---
//! spec_md: doc/specs/sync_lifo.md
//! tags: [lifo, stack, sync]
//! ---
//!
//! Synchronous LIFO (stack) with parameterizable data width and depth.
/// Synchronous last-in first-out memory.
///
/// Push (write_en) and pop (read_en) are sampled on the rising edge of clock.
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

  logic can_write;
  logic can_read;
  logic [ADDR_WIDTH-1:0] write_addr;
  logic [ADDR_WIDTH-1:0] read_addr;
  // derived depth
  // pointer needs to count 0..DEPTH
  // ports
  // synchronous, active-high
  // registered output, visible same-cycle edge
  // storage: vector of DATA_WIDTH words
  logic [DEPTH-1:0] [DATA_WIDTH-1:0] mem;
  // stack pointer: number of elements in stack (0..DEPTH)
  logic [PTR_W-1:0] ptr;
  // combinational helpers (module scope) - ensure comparisons use matching widths
  assign can_write = write_en && !(ptr == PTR_W'($unsigned(DEPTH)));
  assign can_read = read_en && !(ptr == PTR_W'($unsigned(0)));
  assign write_addr = ADDR_WIDTH'(ptr);
  assign read_addr = ADDR_WIDTH'(PTR_W'(ptr - PTR_W'($unsigned(1))));
  // combinational empty/full derived from ptr (typed comparisons)
  assign empty = ptr == PTR_W'($unsigned(0));
  assign full = ptr == PTR_W'($unsigned(DEPTH));
  // default sequential clock domain
  always_ff @(posedge clock) begin
    // synchronous reset takes priority
    if (reset) begin
      ptr <= 0;
      // clear memory to zero
      for (int i = 0; i <= DEPTH - 1; i++) begin
        mem[i] <= 0;
      end
      data_out <= 0;
    end else if (can_write && can_read) begin
      // push then pop: write at current top and present pushed value as output; pointer unchanged
      mem[write_addr] <= data_in;
      data_out <= data_in;
    end else if (can_write) begin
      // push only
      mem[write_addr] <= data_in;
      ptr <= PTR_W'(ptr + PTR_W'($unsigned(1)));
    end else if (can_read) begin
      // pop only: decrement pointer and present top value
      ptr <= PTR_W'(ptr - PTR_W'($unsigned(1)));
      data_out <= mem[read_addr];
    end
    // no operation; retain outputs
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clock) (((!(reset)) && (can_write && can_read)) |-> (int'(write_addr) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_0");
  _auto_bound_vec_1: assert property (@(posedge clock) ((((!(reset)) && (!(can_write && can_read))) && (can_write)) |-> (int'(write_addr) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_1");
  _auto_bound_vec_2: assert property (@(posedge clock) (((((!(reset)) && (!(can_write && can_read))) && (!(can_write))) && (can_read)) |-> (int'(read_addr) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_2");
  // synopsys translate_on

endmodule

