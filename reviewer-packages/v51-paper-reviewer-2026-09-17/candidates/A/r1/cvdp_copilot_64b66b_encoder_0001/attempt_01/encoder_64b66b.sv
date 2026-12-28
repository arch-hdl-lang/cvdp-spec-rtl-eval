//! ---
//! spec_md: doc/specs/encoder_64b66b.md
//! tags: [64b66b, encoder, serial]
//! refs: []
//! ---
//!
//! 64b/66b encoder that implements only the pure-data encoding path.
//! When encoder_control_in == 8'b00000000 the 2-bit sync header 2'b01 is
//! prepended to the 64-bit payload. Otherwise the sync 2'b10 and a
//! zero payload are emitted. Output has 1-cycle registered latency and
//! an active-high asynchronous reset that clears the output to zero.
/// Top-level 64b/66b encoder (pure-data encoding only).
module encoder_64b66b (
  input logic clk_in,
  input logic [63:0] encoder_data_in,
  input logic [7:0] encoder_control_in,
  input logic rst_in,
  output logic [65:0] encoder_data_out
);

  //! Pure-data path chosen when control==0; otherwise emit sync=2'b10 + zero payload.
  always_ff @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
      encoder_data_out <= 0;
    end else begin
      if (encoder_control_in == 0) begin
        encoder_data_out <= {2'd1, encoder_data_in};
      end else begin
        encoder_data_out <= {2'd2, 64'd0};
      end
    end
  end

endmodule

