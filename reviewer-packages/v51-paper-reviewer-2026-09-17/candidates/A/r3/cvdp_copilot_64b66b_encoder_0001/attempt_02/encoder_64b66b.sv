//! ---
//! spec_md: doc/specs/encoder_64b66b.md
//! tags: [64b66b, encoder, serial]
//! refs: []
//! ---
//!
//! Pure-data 64b/66b encoder: when encoder_control_in == 8'b00000000 the output is {2'b01, data};
//! otherwise the output is {2'b10, 64'd0}.
/// 64b/66b encoder (pure-data encoding only).
module encoder_64b66b (
  input logic clk_in,
  input logic rst_in,
  input logic [63:0] encoder_data_in,
  input logic [7:0] encoder_control_in,
  output logic [65:0] encoder_data_out
);

  logic ctrl_zero;
  logic [63:0] zero64;
  logic [65:0] encoded;
  //! Pure-data path only. Sync header=2'b01 when control==0; otherwise 2'b10 and zeroed data.
  assign ctrl_zero = encoder_control_in == 0;
  // When all control bits are zero, emit sync=2'b01 and pass data through.
  // Otherwise emit sync=2'b10 and zero the 64-bit payload (control encoding not supported).
  assign zero64 = 0;
  assign encoded = ctrl_zero ? {1'd1, encoder_data_in} : {2'd2, zero64};
  always_ff @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
      encoder_data_out <= 0;
    end else begin
      encoder_data_out <= encoded;
    end
  end

endmodule

