// binary_to_one_hot_decoder_sequential.sv
// Parameterized sequential binary-to-one-hot decoder
module binary_to_one_hot_decoder_sequential #(
    parameter BINARY_WIDTH = 5,
    parameter OUTPUT_WIDTH = 32
) (
    input  wire [BINARY_WIDTH-1:0] i_binary_in,
    input  wire                    i_clk,
    input  wire                    i_rstb, // active low asynchronous reset
    output reg  [OUTPUT_WIDTH-1:0] o_one_hot_out
);

    // Compute next one-hot in a procedural block to avoid advanced SV features
    // Suppress width-expansion lint for mixed-width comparisons
    // verilator lint_off WIDTHEXPAND
    always @(posedge i_clk or negedge i_rstb) begin
        integer i;
        reg [OUTPUT_WIDTH-1:0] next_one_hot;
        if (!i_rstb) begin
            o_one_hot_out <= {OUTPUT_WIDTH{1'b0}};
        end else begin
            next_one_hot = {OUTPUT_WIDTH{1'b0}};
            for (i = 0; i < OUTPUT_WIDTH; i = i + 1) begin
                if (i == i_binary_in)
                    next_one_hot[i] = 1'b1;
            end
            o_one_hot_out <= next_one_hot;
        end
    end
    // verilator lint_on WIDTHEXPAND

endmodule
