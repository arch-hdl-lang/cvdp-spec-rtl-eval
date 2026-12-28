// complex_multiplier.sv
// Single-cycle-through, one-clock-latency complex multiplier
module complex_multiplier (
    input  logic         clk,
    input  logic         arst_n,
    input  logic signed [15:0] a_real,
    input  logic signed [15:0] a_imag,
    input  logic signed [15:0] b_real,
    input  logic signed [15:0] b_imag,
    output logic signed [31:0] result_real,
    output logic signed [31:0] result_imag
);

// Stage-1 registers: capture inputs
logic signed [15:0] a_real_r, a_imag_r, b_real_r, b_imag_r;

// Asynchronous active-low reset, one-cycle latency pipeline:
// - On rising edge, stage1 registers capture inputs
// - Also on rising edge, results are computed from previous stage1 registers
//   and written to outputs, producing a one-clock latency from inputs -> outputs.

always_ff @(posedge clk or negedge arst_n) begin
    if (!arst_n) begin
        a_real_r  <= '0;
        a_imag_r  <= '0;
        b_real_r  <= '0;
        b_imag_r  <= '0;
        result_real <= '0;
        result_imag <= '0;
    end else begin
        // capture new inputs into stage1
        a_real_r <= a_real;
        a_imag_r <= a_imag;
        b_real_r <= b_real;
        b_imag_r <= b_imag;

        // compute result from previous stage1 registers (one-cycle latency)
        // (a + jb) * (c + jd) = (ac - bd) + j(ad + bc)
        result_real <= (a_real_r * b_real_r) - (a_imag_r * b_imag_r);
        result_imag <= (a_real_r * b_imag_r) + (a_imag_r * b_real_r);
    end
end

endmodule
