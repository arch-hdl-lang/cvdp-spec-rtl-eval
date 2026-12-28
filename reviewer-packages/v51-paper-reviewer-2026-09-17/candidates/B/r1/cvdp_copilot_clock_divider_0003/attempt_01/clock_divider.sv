// clock_divider.sv
// Divides input clock by 2,4,8 based on sel. Active-low async reset (rst_n).
module clock_divider (
    input  logic       clk,
    input  logic       rst_n,
    input  logic [1:0] sel,
    output logic       clk_out
);

// Internal counter and output register
logic [2:0] cnt;
logic clk_out_reg;
assign clk_out = clk_out_reg;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        cnt <= 3'd0;
        clk_out_reg <= 1'b0;
    end else begin
        case (sel)
            2'b00: begin // divide by 2: toggle every clock
                cnt <= 3'd0;
                clk_out_reg <= ~clk_out_reg;
            end
            2'b01: begin // divide by 4: toggle every 2 clocks
                if (cnt == 3'd1) begin
                    cnt <= 3'd0;
                    clk_out_reg <= ~clk_out_reg;
                end else begin
                    cnt <= cnt + 3'd1;
                end
            end
            2'b10: begin // divide by 8: toggle every 4 clocks
                if (cnt == 3'd3) begin
                    cnt <= 3'd0;
                    clk_out_reg <= ~clk_out_reg;
                end else begin
                    cnt <= cnt + 3'd1;
                end
            end
            default: begin // invalid sel: hold output low
                cnt <= 3'd0;
                clk_out_reg <= 1'b0;
            end
        endcase
    end
end

endmodule
