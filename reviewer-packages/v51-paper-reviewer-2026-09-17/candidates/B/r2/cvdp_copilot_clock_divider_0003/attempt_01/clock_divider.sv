module clock_divider (
    input  logic       clk,
    input  logic       rst_n,
    input  logic [1:0] sel,
    output logic       clk_out
);

// 3-bit free-running counter; bit[0] divides by 2, bit[1] by 4, bit[2] by 8
logic [2:0] ctr;

// Valid selection: 00, 01, 10. 11 is invalid and forces output low.
logic sel_valid;
assign sel_valid = (sel == 2'b00) || (sel == 2'b01) || (sel == 2'b10);

// Asynchronous active-low reset for the counter
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        ctr <= 3'b000;
    else
        ctr <= ctr + 3'd1;
end

// Output mux: choose the appropriate counter bit or hold 0 for invalid sel
always_comb begin
    if (!rst_n)
        clk_out = 1'b0;
    else if (!sel_valid)
        clk_out = 1'b0;
    else begin
        unique case (sel)
            2'b00: clk_out = ctr[0];
            2'b01: clk_out = ctr[1];
            2'b10: clk_out = ctr[2];
            default: clk_out = 1'b0;
        endcase
    end
end

endmodule
