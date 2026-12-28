module sync_lifo #(
  parameter int DATA_WIDTH = 8,
  parameter int ADDR_WIDTH = 3,
  localparam int DEPTH_POW2 = 1 << ADDR_WIDTH,
  localparam int COUNT_W = ADDR_WIDTH + 1,
  localparam [COUNT_W-1:0] DEPTH_VAL = 1 << ADDR_WIDTH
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

  logic [COUNT_W-1:0] zero_val;
  // storage as an array of registers; reset clears contents
  logic [DEPTH_POW2-1:0] [DATA_WIDTH-1:0] mem;
  logic [COUNT_W-1:0] count_r;
  // Typed local param and helper to avoid simulator width-expansion/truncation warnings
  assign zero_val = 0;
  assign empty = count_r == zero_val;
  assign full = count_r == DEPTH_VAL;
  // Sequential behavior: synchronous push/pop. Read returns top (last written) element.
  always_ff @(posedge clock) begin
    if (reset) begin
      count_r <= 0;
      data_out <= 0;
      for (int __ri0 = 0; __ri0 < DEPTH_POW2; __ri0++) begin
        mem[__ri0] <= 0;
      end
    end else begin
      // simultaneous read+write: perform pop then push at same address (depth unchanged)
      if (read_en && count_r != zero_val && write_en && count_r != DEPTH_VAL) begin
        // read top element (count_r - 1) and overwrite it with data_in
        data_out <= mem[ADDR_WIDTH'(count_r - 1)];
        mem[ADDR_WIDTH'(count_r - 1)] <= data_in;
      end else if (read_en && count_r != zero_val) begin
        // pop: present top element and decrement pointer
        data_out <= mem[ADDR_WIDTH'(count_r - 1)];
        count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(count_r - 1);
      end else if (write_en && count_r != DEPTH_VAL) begin
        // push: write at current count index then increment
        mem[ADDR_WIDTH'(count_r)] <= data_in;
        count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(count_r + 1);
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clock) disable iff (reset) ((read_en && count_r != zero_val && write_en && count_r != DEPTH_VAL) |-> (int'(ADDR_WIDTH'(count_r - 1)) < (DEPTH_POW2))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_0");
  _auto_bound_vec_1: assert property (@(posedge clock) disable iff (reset) (((!(read_en && count_r != zero_val && write_en && count_r != DEPTH_VAL)) && (read_en && count_r != zero_val)) |-> (int'(ADDR_WIDTH'(count_r - 1)) < (DEPTH_POW2))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_1");
  _auto_bound_vec_2: assert property (@(posedge clock) disable iff (reset) ((((!(read_en && count_r != zero_val && write_en && count_r != DEPTH_VAL)) && (!(read_en && count_r != zero_val))) && (write_en && count_r != DEPTH_VAL)) |-> (int'(ADDR_WIDTH'(count_r)) < (DEPTH_POW2))))
    else $fatal(1, "BOUNDS VIOLATION: sync_lifo._auto_bound_vec_2");
  // synopsys translate_on

endmodule

