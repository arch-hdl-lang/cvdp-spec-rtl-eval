// moving_average.sv
// Computes integer moving average of last 8 unsigned 12-bit samples.
module moving_average (
    input  logic        clk,
    input  logic        reset, // synchronous active-high reset
    input  logic [11:0] data_in,
    output logic [11:0] data_out
);

    // Parameters
    localparam int WIDTH = 12;
    localparam int N = 8;
    localparam int IDX_WIDTH = 3; // log2(8)
    localparam int SUM_WIDTH = WIDTH + IDX_WIDTH; // 12+3 = 15 bits sufficient

    // Storage for last N samples as a flat vector to ease indexed slicing
    logic [WIDTH*N-1:0] buf_flat;

    // Index into circular buffer
    logic [IDX_WIDTH-1:0] idx;

    // Running sum
    logic [SUM_WIDTH-1:0] sum;

    // Combinational next-sum calculation (extends operands to SUM_WIDTH)
    wire [SUM_WIDTH-1:0] sum_calc = sum
        - {{(SUM_WIDTH-WIDTH){1'b0}}, buf_flat[idx*WIDTH +: WIDTH]}
        + {{(SUM_WIDTH-WIDTH){1'b0}}, data_in};

    // Sequential logic: synchronous reset
    always_ff @(posedge clk) begin
        if (reset) begin
            // clear buffer and sum on synchronous reset
            integer i;
            for (i = 0; i < N; i = i + 1) begin
                buf_flat[i*WIDTH +: WIDTH] <= '0;
            end
            idx <= '0;
            sum <= '0;
            data_out <= '0;
        end else begin
            // update buffer and sum
            buf_flat[idx*WIDTH +: WIDTH] <= data_in;
            sum <= sum_calc;
            idx <= idx + 1'b1; // wraps because width is IDX_WIDTH
            // Output is integer average (sum_calc / 8).  Select WIDTH bits to avoid truncation warnings.
            data_out <= sum_calc[IDX_WIDTH +: WIDTH];
        end
    end

endmodule
