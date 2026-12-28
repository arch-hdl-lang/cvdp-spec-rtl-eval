// complex_multiplier.sv
// One-cycle latency complex multiplier with asynchronous active-low reset
module complex_multiplier (
    input  wire        clk,
    input  wire        arst_n,
    input  wire signed [15:0] a_real,
    input  wire signed [15:0] a_imag,
    input  wire signed [15:0] b_real,
    input  wire signed [15:0] b_imag,
    output reg  signed [31:0] result_real,
    output reg  signed [31:0] result_imag
);

// Combinational partial products (signed)
wire signed [31:0] mul_ar_br = a_real * b_real;
wire signed [31:0] mul_ai_bi = a_imag * b_imag;
wire signed [31:0] mul_ar_bi = a_real * b_imag;
wire signed [31:0] mul_ai_br = a_imag * b_real;

// Next-cycle results (combinational)
wire signed [31:0] real_next = mul_ar_br - mul_ai_bi;
wire signed [31:0] imag_next = mul_ar_bi + mul_ai_br;

// Registered outputs: one-cycle latency. Asynchronous active-low reset.
always @(posedge clk or negedge arst_n) begin
    if (!arst_n) begin
        result_real <= 32'sd0;
        result_imag <= 32'sd0;
    end else begin
        result_real <= real_next;
        result_imag <= imag_next;
    end
end

endmodule
