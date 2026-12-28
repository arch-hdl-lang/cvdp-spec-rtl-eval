module perfect_squares_generator (
    input  clk,
    input  reset, // async active-high
    output reg [31:0] sqr_o
);

// internal registers
reg [31:0] n;        // base number (n)
reg [31:0] sqr;      // current square

// combinational next-square computation (64-bit intermediate)
wire [63:0] next64;
assign next64 = {32'd0, sqr} + (64'd2 * {32'd0, n} + 64'd1);

always @(posedge clk or posedge reset) begin
    if (reset) begin
        // asynchronous reset: initialize to first square
        n   <= 32'd1;
        sqr <= 32'd1;
    end else begin
        // if already saturated, hold max value
        if (sqr == 32'hFFFF_FFFF) begin
            sqr <= 32'hFFFF_FFFF;
            n   <= n;
        end else begin
            if (next64 > 64'hFFFF_FFFF) begin
                sqr <= 32'hFFFF_FFFF; // saturate on overflow
                n   <= n; // stop advancing n once saturated
            end else begin
                sqr <= next64[31:0];
                n   <= n + 32'd1;
            end
        end
    end
end

// output
always @(*) sqr_o = sqr;

endmodule
