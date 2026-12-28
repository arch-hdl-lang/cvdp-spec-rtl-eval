// dbi_enc.sv - DBI encoder
module dbi_enc (
    input  logic         clk,
    input  logic         rst_n,
    input  logic [39:0]  data_in,
    output logic [39:0]  data_out,
    output logic [1:0]   dbi_cntrl
);

    // Split groups: group1 = MSBs [39:20], group0 = LSBs [19:0]
    localparam int GW = 20;

    // Registered state: previous data (stored as last cycle's data_out)
    logic [39:0] prev_data_r;
    logic [39:0] data_out_r;
    logic [1:0]  dbi_cntrl_r;

    // Combinational signals
    logic [GW-1:0] curr_g1, curr_g0;
    logic [GW-1:0] prev_g1, prev_g0;
    logic [GW-1:0] diff_g1, diff_g0;
    logic [4:0]    cnt_g1, cnt_g0; // can count up to 20 -> 5 bits
    logic [1:0]    dbi_next;
    logic [39:0]   data_out_next;
    logic [GW-1:0] out_g1;
    logic [GW-1:0] out_g0;

    assign curr_g1 = data_in[39:20];
    assign curr_g0 = data_in[19:0];
    assign prev_g1 = prev_data_r[39:20];
    assign prev_g0 = prev_data_r[19:0];

    assign diff_g1 = curr_g1 ^ prev_g1;
    assign diff_g0 = curr_g0 ^ prev_g0;

    // Combinational assignments
    assign cnt_g1 = $countones(diff_g1);
    assign cnt_g0 = $countones(diff_g0);

    assign dbi_next[1] = (cnt_g1 > 5'd10);
    assign dbi_next[0] = (cnt_g0 > 5'd10);

    assign out_g1 = dbi_next[1] ? ~curr_g1 : curr_g1;
    assign out_g0 = dbi_next[0] ? ~curr_g0 : curr_g0;
    assign data_out_next = {out_g1, out_g0};

    // Sequential: register outputs and prev_data. Asynchronous active-low reset.
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            prev_data_r  <= 40'h0000_0000_0;
            data_out_r   <= 40'h0000_0000_0;
            dbi_cntrl_r  <= 2'b00;
        end else begin
            data_out_r  <= data_out_next;
            dbi_cntrl_r <= dbi_next;
            // previous data for next comparison is the current cycle's data_out
            prev_data_r <= data_out_next;
        end
    end

    // Output assignments
    assign data_out  = data_out_r;
    assign dbi_cntrl = dbi_cntrl_r;

endmodule
