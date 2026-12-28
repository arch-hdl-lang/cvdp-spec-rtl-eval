// signed_unsigned_comparator.sv
// Parameterized comparator: signed mode or magnitude mode (ignores sign bit)
module signed_unsigned_comparator #(
    parameter int WIDTH = 5
) (
    input  logic [WIDTH-1:0] i_A,
    input  logic [WIDTH-1:0] i_B,
    input  logic             i_enable,
    input  logic             i_mode, // 1: signed mode, 0: magnitude mode
    output logic             o_greater,
    output logic             o_less,
    output logic             o_equal
);

    // Magnitude width: at least 1 to avoid zero-width vectors
    localparam int MAG_WIDTH = (WIDTH > 1) ? (WIDTH - 1) : 1;

    // Interpret full inputs as signed values when in signed mode
    wire signed [WIDTH-1:0] sA = $signed(i_A);
    wire signed [WIDTH-1:0] sB = $signed(i_B);

    // Magnitudes ignore the MSB (sign bit). If WIDTH==1, treat magnitude as 0.
    wire [MAG_WIDTH-1:0] magA = (WIDTH > 1) ? i_A[WIDTH-2:0] : {MAG_WIDTH{1'b0}};
    wire [MAG_WIDTH-1:0] magB = (WIDTH > 1) ? i_B[WIDTH-2:0] : {MAG_WIDTH{1'b0}};

    // Comparisons according to mode
    wire cmp_greater = i_mode ? (sA > sB) : (magA > magB);
    wire cmp_less    = i_mode ? (sA < sB) : (magA < magB);
    wire cmp_equal   = i_mode ? (sA == sB) : (magA == magB);

    // Outputs are only active when enabled
    assign o_greater = i_enable ? cmp_greater : 1'b0;
    assign o_less    = i_enable ? cmp_less    : 1'b0;
    assign o_equal   = i_enable ? cmp_equal   : 1'b0;

endmodule
