// dbi_enc.sv
// Data Bus Inversion encoder per specification
module dbi_enc (
    input  logic        clk,
    input  logic        rst_n,     // active-low asynchronous reset
    input  logic [39:0] data_in,
    output logic [39:0] data_out,
    output logic  [1:0] dbi_cntrl
);

    // previous data register (stores previous cycle's data_out)
    logic [39:0] prev_data;

    // locals
    logic [19:0] cur0, cur1;
    int cnt0, cnt1;
    logic c0, c1;
    logic [39:0] next_out;

    // popcount function for 20-bit vectors
    function automatic int popcount20(input logic [19:0] v);
        int i;
        int sum;
        begin
            sum = 0;
            for (i = 0; i < 20; i = i + 1)
                sum = sum + v[i];
            popcount20 = sum;
        end
    endfunction

    // Sequential logic: asynchronous active-low reset
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_out   <= 40'h00_0000_0000;
            dbi_cntrl  <= 2'b00;
            prev_data  <= 40'h00_0000_0000;
        end else begin
            // current groups
            cur0 <= data_in[19:0];     // group-0 LSBs
            cur1 <= data_in[39:20];    // group-1 MSBs

            // count differing bits between current input groups and previous stored groups
            cnt0 <= popcount20(cur0 ^ prev_data[19:0]);
            cnt1 <= popcount20(cur1 ^ prev_data[39:20]);

            // determine control bits: set when more than 10 bits differ
            c0 <= (cnt0 > 10);
            c1 <= (cnt1 > 10);

            // form next data_out based on control bits
            next_out[19:0]  <= c0 ? ~cur0 : cur0;
            next_out[39:20] <= c1 ? ~cur1 : cur1;

            // update outputs and previous-data register
            dbi_cntrl <= {c1, c0};
            data_out  <= next_out;
            prev_data <= next_out; // store current cycle's data_out for next comparison
        end
    end

endmodule
