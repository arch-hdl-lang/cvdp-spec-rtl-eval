// perfect_squares_generator.sv
// Generates perfect squares starting from 1, using incremental differences.
module perfect_squares_generator (
    input  logic clk,
    input  logic reset, // asynchronous, active-high
    output logic [31:0] sqr_o
);

localparam logic [31:0] MAX32 = 32'hFFFF_FFFF;

// current square and next difference (odd increments: 3,5,7,...)
logic [31:0] square_reg;
logic [31:0] delta_reg; // next increment to add to square
logic saturated;

// combinational output
assign sqr_o = square_reg;

// sequential logic: async reset
always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
        // Initialize to first square (1) immediately on reset
        square_reg <= 32'd1;
        delta_reg  <= 32'd3; // next add will produce 4
        saturated  <= 1'b0;
    end else begin
        if (saturated) begin
            // stay saturated
            square_reg <= MAX32;
            delta_reg  <= delta_reg;
            saturated  <= 1'b1;
        end else begin
            // compute next in extended width to detect overflow
            logic [32:0] next_ext;
            next_ext = {1'b0, square_reg} + {1'b0, delta_reg};
            if (next_ext > {1'b0, MAX32}) begin
                square_reg <= MAX32;
                saturated  <= 1'b1;
                delta_reg  <= delta_reg; // hold
            end else begin
                square_reg <= next_ext[31:0];
                delta_reg  <= delta_reg + 32'd2;
                saturated  <= 1'b0;
            end
        end
    end
end

endmodule
