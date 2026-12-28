// moving_average.sv
// Computes the integer moving average (over last 8 samples) of 12-bit unsigned inputs.
module moving_average (
    input  logic        clk,
    input  logic        reset, // synchronous active-high
    input  logic [11:0] data_in,
    output logic [11:0] data_out
);

    // Parameters
    // localparam int DEPTH = 8; // depth constant (unused with shift-register implementation)
    localparam int WIDTH = 12;
    localparam int SUM_WIDTH = 16; // enough for 8*4095 = 32760

    // Sample buffer implemented as shift-register fields (avoid unpacked arrays)
    logic [WIDTH-1:0] buf0, buf1, buf2, buf3, buf4, buf5, buf6, buf7;
    logic [SUM_WIDTH-1:0] sum_reg;
    // idx no longer required with shift-register approach
    // combinational helper: compute new sum from current sum, oldest stage (buf7) and incoming data
    logic [SUM_WIDTH-1:0] new_sum_comb;

    // new_sum_comb is combinational: newest sum = current sum - oldest + data_in
    assign new_sum_comb = sum_reg - { {(SUM_WIDTH-WIDTH){1'b0}}, buf7 } + { {(SUM_WIDTH-WIDTH){1'b0}}, data_in };
    // registered output
    logic [11:0] out_reg;

    assign data_out = out_reg;

    // Synchronous logic
    always_ff @(posedge clk) begin
        if (reset) begin
            // Clear buffer, sum, index and output on reset
            // clear shift registers
            buf0 <= '0;
            buf1 <= '0;
            buf2 <= '0;
            buf3 <= '0;
            buf4 <= '0;
            buf5 <= '0;
            buf6 <= '0;
            buf7 <= '0;
            sum_reg <= '0;
            out_reg <= '0;
        end else begin
            // shift stages
            buf7 <= buf6;
            buf6 <= buf5;
            buf5 <= buf4;
            buf4 <= buf3;
            buf3 <= buf2;
            buf2 <= buf1;
            buf1 <= buf0;
            buf0 <= data_in;

            // Compute new sum and update registers so output reflects newest sample
            sum_reg <= new_sum_comb;
            // Update output: integer average = new_sum_comb / 8 (take bits [14:3])
            out_reg <= new_sum_comb[14:3];
        end
    end

endmodule
