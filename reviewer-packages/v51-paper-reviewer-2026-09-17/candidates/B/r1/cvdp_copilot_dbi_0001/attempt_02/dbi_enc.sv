// dbi_enc.sv
// Data Bus Inversion (DBI) encoder
module dbi_enc (
    input  logic        clk,
    input  logic        rst_n,     // active-low asynchronous reset
    input  logic [39:0] data_in,
    output logic [39:0] data_out,
    output logic  [1:0] dbi_cntrl
);

    // Registered previous data (holds last cycle's transmitted data_out)
    logic [39:0] prev_data;

    // Split current input and previous data into two 20-bit groups
    logic [19:0] in0, in1;      // in0 = LSB group, in1 = MSB group
    logic [19:0] p0, p1;        // previous groups

    // Combinational xor and popcount results
    logic [19:0] xor0, xor1;
    logic [5:0]  cnt0, cnt1;    // counts 0..20
    logic        c0, c1;        // control bits
    logic [19:0] out0, out1;    // next output groups

    // popcount for 20-bit vector
    function automatic logic [5:0] popcount20(input logic [19:0] v);
        int i;
        logic [5:0] sum;
        begin
            sum = 6'd0;
            for (i = 0; i < 20; i = i + 1)
                sum = sum + v[i];
            popcount20 = sum;
        end
    endfunction

    // Combinational grouping and difference counting
    always_comb begin
        in0  = data_in[19:0];
        in1  = data_in[39:20];
        p0   = prev_data[19:0];
        p1   = prev_data[39:20];

        xor0 = in0 ^ p0;
        xor1 = in1 ^ p1;

        cnt0 = popcount20(xor0);
        cnt1 = popcount20(xor1);

        c0   = (cnt0 > 6'd10);
        c1   = (cnt1 > 6'd10);

        out0 = c0 ? ~in0 : in0;
        out1 = c1 ? ~in1 : in1;
    end

    // Sequential registers: outputs and prev_data updated on rising edge
    // Asynchronous active-low reset: when rst_n is low, outputs are zero
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_out  <= 40'h00_0000_0000;
            dbi_cntrl <= 2'b00;
            prev_data <= 40'h00_0000_0000;
        end else begin
            data_out  <= {out1, out0};
            dbi_cntrl <= {c1, c0};
            prev_data <= {out1, out0};
        end
    end

endmodule

