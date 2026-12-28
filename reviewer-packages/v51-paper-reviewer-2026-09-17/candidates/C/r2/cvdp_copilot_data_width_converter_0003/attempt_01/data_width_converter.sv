module data_width_converter #(
  localparam int COUNT_W = 2
) (
  input logic clk,
  input logic reset,
  input logic [31:0] data_in,
  input logic data_valid,
  output logic [127:0] o_data_out,
  output logic o_data_out_valid
);

  // Internal buffer for the first three 32-bit words. The fourth word
  // is provided directly as the incoming data_in when the quartet completes.
  logic [31:0] b0;
  logic [31:0] b1;
  logic [31:0] b2;
  // Count of stored samples (0..3). Use 2 bits (0..3) to represent collected words.
  // = 2
  logic [COUNT_W-1:0] count_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      b0 <= 0;
      b1 <= 0;
      b2 <= 0;
      count_r <= 0;
      o_data_out <= 0;
      o_data_out_valid <= 0;
    end else begin
      // Default: clear next-cycle output valid unless we explicitly set it
      o_data_out_valid <= 1'b0;
      if (data_valid) begin
        // If we've already collected three words (count_r == 3), the
        // current data_in completes the quartet — produce output.
        if (count_r == 3) begin
          // Fourth sample received — produce concatenated 128-bit word
          // Order: buffer[0] (first) becomes MSB chunk, buffer[3]/data_in is LSB
          o_data_out <= {b0, b1, b2, data_in};
          o_data_out_valid <= 1'b1;
          // Clear buffers and counter to prepare for next quartet
          b0 <= 0;
          b1 <= 0;
          b2 <= 0;
          count_r <= 0;
        end else begin
          // Store incoming word into the next slot (order-preserving)
          unique case (count_r)
            0: begin
              b0 <= data_in;
            end
            1: begin
              b1 <= data_in;
            end
            2: begin
              b2 <= data_in;
            end
          endcase
          // Not yet collected four samples: advance counter
          count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(count_r + 1);
        end
      end
    end
  end

endmodule

