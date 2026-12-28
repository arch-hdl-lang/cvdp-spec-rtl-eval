// perfect_squares_generator.sv
// Generates sequence of perfect squares: 1,4,9,16,... Saturates at 32'hFFFFFFFF.
module perfect_squares_generator(
    input  logic        clk,
    input  logic        reset, // asynchronous, active-high
    output logic [31:0] sqr_o
);

    // internal base counter (n) where current square = n^2
    logic [31:0] n_reg;

    // compute next square using incremental formula: (n+1)^2 = n^2 + 2n + 1
    wire [63:0] next_ext = {32'd0, sqr_o} + ((({32'd0, n_reg} << 1) + 64'd1));

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            n_reg <= 32'd1;
            // on reset produce first square = 1
            // output is driven immediately while reset is asserted
            // and will continue sequence after reset release
            // (first clock after reset => next square = 4)
            // use non-saturating assignment here
            // to ensure correct initial value
            // (saturation handled during normal operation)
            // set output
            // Note: sqr_o is updated as a register below
            // in SystemVerilog, outputs declared as logic can be assigned here
            // directly.
            // Assign initial square
            // Use blocking assignment not needed; using non-blocking for regs
            // consistent with sequential logic.
            // (non-blocking below)
            // Set output to 1
            // Direct assignment:
            // sqr_o <= 32'd1;
            // But sqr_o is an output logic; assign below.
            // To avoid duplicate comments, assign:
            // (see below)
            // We'll set sqr_o here:
            // (Do it)
            //
            // actual assignment:
            //
            // (kept concise)
            
            // Set output
            //
            //
            
            // final:
            sqr_o <= 32'd1;
        end else begin
            // if already saturated, hold max
            if (sqr_o == 32'hFFFFFFFF) begin
                sqr_o <= 32'hFFFFFFFF;
            end else begin
                if (next_ext > 64'hFFFFFFFF) begin
                    sqr_o <= 32'hFFFFFFFF;
                end else begin
                    sqr_o <= next_ext[31:0];
                    n_reg <= n_reg + 32'd1;
                end
            end
        end
    end

endmodule
