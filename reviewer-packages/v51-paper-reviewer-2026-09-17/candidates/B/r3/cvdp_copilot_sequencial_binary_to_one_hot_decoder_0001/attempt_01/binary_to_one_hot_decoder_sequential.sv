// binary_to_one_hot_decoder_sequential.sv
// Parameterized sequential binary-to-one-hot decoder
module binary_to_one_hot_decoder_sequential #(
    parameter int BINARY_WIDTH = 5,
    parameter int OUTPUT_WIDTH = 32
) (
    input  logic [BINARY_WIDTH-1:0] i_binary_in,
    input  logic                   i_clk,
    input  logic                   i_rstb, // asynchronous active-low reset
    output logic [OUTPUT_WIDTH-1:0] o_one_hot_out
);

// Function to produce one-hot vector from binary index safely
function automatic logic [OUTPUT_WIDTH-1:0] make_one_hot(input logic [BINARY_WIDTH-1:0] idx);
    logic [OUTPUT_WIDTH-1:0] tmp;
    begin
        tmp = '0;
        // assume idx is in range given parameter constraints; set corresponding bit
        tmp[idx] = 1'b1;
        make_one_hot = tmp;
    end
endfunction

// Sequential register with asynchronous active-low reset
always @(posedge i_clk or negedge i_rstb) begin
    if (!i_rstb) begin
        o_one_hot_out <= '0;
    end else begin
        o_one_hot_out <= make_one_hot(i_binary_in);
    end
end

endmodule
