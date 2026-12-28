//! ---
//! spec_md: doc/specs/cascaded_adder.md
//! tags: [adder, pipeline, arithmetic]
//! ---
//!
//! Cascaded adder: samples a flattened vector of N elements when i_valid is high,
//! performs a cascaded combinational addition across the N lanes, and presents
//! the summed result after two clock cycles (input capture + output register).
/// Cascaded adder module.
///
/// Registers the flattened input when i_valid is asserted, sums the registered
/// lanes combinationally, and registers the final sum to the output.
module cascaded_adder #(
  parameter int IN_DATA_WIDTH = 16,
  parameter int IN_DATA_NS = 4,
  localparam int OUT_W = IN_DATA_WIDTH + $clog2(IN_DATA_NS)
) (
  input logic clk,
  input logic rst_n,
  input logic i_valid,
  input logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] i_data,
  output logic o_valid,
  output logic [OUT_W-1:0] o_data
);

  function automatic logic [OUT_W-1:0] add_all(input logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] d);
    logic [OUT_W-1:0] acc;
    logic [IN_DATA_WIDTH-1:0] lane;
    acc = 0;
    for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
      lane = d[i * IN_DATA_WIDTH +: IN_DATA_WIDTH];
      acc = (OUT_W > IN_DATA_WIDTH ? OUT_W : IN_DATA_WIDTH)'(acc + lane);
    end
    add_all = acc;
  endfunction
  
  logic [OUT_W-1:0] sum_comb;
  // active-low asynchronous reset per spec
  // Input capture stage (first pipeline register)
  logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] in_reg_data;
  logic in_reg_valid;
  // Sample input when i_valid is asserted; otherwise hold previous state
  // Helper function: add all packed lanes in a flattened vector
  // use +: part-select to keep indices compatible with SV tools
  // Combinational cascaded addition of the registered lanes (module-scope wire)
  assign sum_comb = add_all(in_reg_data);
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      in_reg_data <= 0;
      in_reg_valid <= 1'b0;
    end else begin
      if (i_valid) begin
        in_reg_data <= i_data;
        in_reg_valid <= 1'b1;
      end else begin
        in_reg_valid <= 1'b0;
      end
    end
  end
  // Output register stage (second pipeline register)
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      o_data <= 0;
      o_valid <= 1'b0;
    end else begin
      o_data <= sum_comb;
      o_valid <= in_reg_valid;
    end
  end

endmodule

