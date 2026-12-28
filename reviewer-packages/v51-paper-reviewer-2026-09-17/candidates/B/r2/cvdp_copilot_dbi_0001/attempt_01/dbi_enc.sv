// dbi_enc.sv - Data Bus Inversion (DBI) encoder
// Top-level module: dbi_enc

module dbi_enc (
    input  logic        clk,
    input  logic        rst_n, // active-low asynchronous reset
    input  logic [39:0] data_in,
    output logic [39:0] data_out,
    output logic [1:0]  dbi_cntrl
);

localparam int GWIDTH = 20;
localparam int THRESH = 10;

// Registers
logic [39:0] data_out_reg;
logic [1:0]  dbi_cntrl_reg;
logic [39:0] prev_reg; // stores previous cycle's data_out

// Wires for groups
logic [GWIDTH-1:0] grp0_cur, grp1_cur;
logic [GWIDTH-1:0] prev0, prev1;
logic [GWIDTH-1:0] diff0, diff1;
int cnt0, cnt1;
logic next_cntrl0, next_cntrl1;
logic [GWIDTH-1:0] next_grp0_out, next_grp1_out;
logic [39:0] next_data_out;

assign grp0_cur = data_in[19:0];
assign grp1_cur = data_in[39:20];
assign prev0    = prev_reg[19:0];
assign prev1    = prev_reg[39:20];
assign diff0    = grp0_cur ^ prev0;
assign diff1    = grp1_cur ^ prev1;

// Count ones function for GWIDTH bits
function automatic int count_ones(input logic [GWIDTH-1:0] v);
    int i;
    int s;
    begin
        s = 0;
        for (i = 0; i < GWIDTH; i = i + 1) begin
            if (v[i]) s = s + 1;
        end
        return s;
    end
endfunction

always_comb begin
    cnt0 = count_ones(diff0);
    cnt1 = count_ones(diff1);

    next_cntrl0 = (cnt0 > THRESH);
    next_cntrl1 = (cnt1 > THRESH);

    next_grp0_out = next_cntrl0 ? ~grp0_cur : grp0_cur;
    next_grp1_out = next_cntrl1 ? ~grp1_cur : grp1_cur;

    next_data_out = {next_grp1_out, next_grp0_out};
end

// Sequential registers with asynchronous active-low reset
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        data_out_reg  <= '0;
        dbi_cntrl_reg <= 2'b00;
        prev_reg      <= '0;
    end else begin
        data_out_reg  <= next_data_out;
        dbi_cntrl_reg <= {next_cntrl1, next_cntrl0};
        // store the encoded data_out for next comparison
        prev_reg      <= next_data_out;
    end
end

assign data_out  = data_out_reg;
assign dbi_cntrl = dbi_cntrl_reg;

endmodule
