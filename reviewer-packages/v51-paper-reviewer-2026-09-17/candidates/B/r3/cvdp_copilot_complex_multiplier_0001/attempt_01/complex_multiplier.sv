// complex_multiplier.sv
// Single-cycle-latency complex multiplier with asynchronous active-low reset
module complex_multiplier (
    input  logic        clk,
    input  logic        arst_n,
    input  logic signed [15:0] a_real,
    input  logic signed [15:0] a_imag,
    input  logic signed [15:0] b_real,
    input  logic signed [15:0] b_imag,
    output logic signed [31:0] result_real,
    output logic signed [31:0] result_imag
);

// Intermediate signed products (32-bit)
logic signed [31:0] ac;
logic signed [31:0] bd;
logic signed [31:0] ad;
logic signed [31:0] bc;

// Registered outputs (one-cycle latency)
logic signed [31:0] result_real_r;
logic signed [31:0] result_imag_r;

// Combinational multiplications
always_comb begin
    ac = a_real * b_real;
    bd = a_imag * b_imag;
    ad = a_real * b_imag;
    bc = a_imag * b_real;
end

// Registers with asynchronous active-low reset
always_ff @(posedge clk or negedge arst_n) begin
    if (!arst_n) begin
        result_real_r <= '0;
        result_imag_r <= '0;
    end else begin
        result_real_r <= ac - bd;
        result_imag_r <= ad + bc;
    end
end

assign result_real = result_real_r;
assign result_imag = result_imag_r;

endmodule
