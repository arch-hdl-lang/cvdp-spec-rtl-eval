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

  logic [PTR_W-1:0] top_idx;
  // Derived
  // need count range 0..DEPTH
  // Ports
  // data_out is registered and updates on the rising edge when a read occurs
  // Storage and pointer (all reset to 0 on synchronous reset)
  logic [PTR_W-1:0] sp;
  // stack pointer / occupancy
  logic [DEPTH-1:0] [DATA_WIDTH-1:0] mem;
  // memory array
  // Combinational views
  assign empty = sp == 0;
  assign full = sp == DEPTH;
  // Helper index (safe to compute; guarded before use)
  assign top_idx = (PTR_W > 1 ? PTR_W : 1)'(sp - 1);
  // Sequential behaviour on rising clock (synchronous reset is handled by reg defaults)
  always_ff @(posedge clock) begin
    if (reset) begin
      data_out <= 0;
      for (int __ri0 = 0; __ri0 < DEPTH; __ri0++) begin
        mem[__ri0] <= 0;
      end
      sp <= 0;
    end else begin
      // Prioritized/exclusive actions implemented with guarded branches
      // Note: RHS sample pre-update state (mem and sp read the pre-edge values).
      unique if (write_en && !full && !read_en) begin
        // Push only
        mem[sp] <= data_in;
        sp <= (PTR_W > 1 ? PTR_W : 1)'(sp + 1);
      end else if (read_en && !empty && !write_en) begin
        // Pop only
        data_out <= mem[top_idx];
        sp <= (PTR_W > 1 ? PTR_W : 1)'(sp - 1);
      end else if (write_en && read_en) begin
        // Both asserted: handle depending on emptiness/fullness
        // If empty: act as a push-only (no pop possible)
        if (sp == 0) begin
          mem[sp] <= data_in;
          sp <= (PTR_W > 1 ? PTR_W : 1)'(sp + 1);
        end else begin
          // Non-empty: perform a pop (capture current top to data_out)
          // and simultaneously replace the top with the new write data.
          // This keeps occupancy unchanged (push+pop semantics).
          data_out <= mem[top_idx];
          mem[top_idx] <= data_in;
        end
      end
      // sp unchanged
      // neither write nor read or write to full / read from empty: hold state
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clock) disable iff (reset) ((write_en && !full && !read_en) |-> (int'(sp) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_0");
  _auto_bound_vec_1: assert property (@(posedge clock) disable iff (reset) (((!(write_en && !full && !read_en)) && (read_en && !empty && !write_en)) |-> (int'(top_idx) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_1");
  _auto_bound_vec_2: assert property (@(posedge clock) disable iff (reset) (((((!(write_en && !full && !read_en)) && (!(read_en && !empty && !write_en))) && (write_en && read_en)) && (sp == 0)) |-> (int'(sp) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_2");
  _auto_bound_vec_3: assert property (@(posedge clock) disable iff (reset) (((((!(write_en && !full && !read_en)) && (!(read_en && !empty && !write_en))) && (write_en && read_en)) && (!(sp == 0))) |-> (int'(top_idx) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_3");
  // synopsys translate_on

endmodule

