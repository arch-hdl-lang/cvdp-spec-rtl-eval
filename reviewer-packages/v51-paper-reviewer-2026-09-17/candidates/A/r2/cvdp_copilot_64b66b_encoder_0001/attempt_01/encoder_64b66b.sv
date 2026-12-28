//! ---
//! spec_md: doc/specs/encoder_64b66b.md
//! tags: [64b66b, encoder, serial]
//! refs: []
//! ---
//!
//! 64b/66b encoder implementing only the pure-data encoding path (control==0).
/// 64b/66b encoder (pure-data encoding only).
///
/// Accepts a 64-bit data word and an 8-bit control mask. When control==8'b00000000
/// the encoder outputs {2'b01, data}. Otherwise it outputs {2'b10, 64'd0}.
module encoder_64b66b (
  input logic clk_in,
  input logic rst_in,
  input logic [63:0] encoder_data_in,
  input logic [7:0] encoder_control_in,
  output logic [65:0] encoder_data_out
);

  logic [1:0] header;
  logic [63:0] payload;
  logic [65:0] encoded;
  //! Pure-data (control==0) path implemented; control octets map to zero payload.
  // Combinational encoded value: header plus 64-bit payload (zeroed when control present)
  assign header = encoder_control_in == 0 ? 2'd1 : 2'd2;
  assign payload = encoder_control_in == 0 ? encoder_data_in : 0;
  assign encoded = {header, payload};
  always_ff @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
      encoder_data_out <= 0;
    end else begin
      // One-cycle latency: drive the registered output with the encoded value
      encoder_data_out <= encoded;
    end
  end

endmodule

