module clock_divider (
    input  logic       clk,
    input  logic       rst_n,
    input  logic [1:0] sel,
    output logic       clk_out
);

// Small counter to generate divide-by-2/4/8 by toggling clk_out
logic [2:0] counter;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        counter <= 3'd0;
        clk_out <= 1'b0;
    end else begin
        unique case (sel)
            2'b00: begin // divide by 2: toggle every clock
                counter <= 3'd0;
                clk_out <= ~clk_out;
            end
            2'b01: begin // divide by 4: toggle every 2 clocks
                if (counter == 3'd1) begin
                    counter <= 3'd0;
                    clk_out <= ~clk_out;
                end else begin
                    counter <= counter + 3'd1;
                end
            end
            2'b10: begin // divide by 8: toggle every 4 clocks
                if (counter == 3'd3) begin
                    counter <= 3'd0;
                    clk_out <= ~clk_out;
                end else begin
                    counter <= counter + 3'd1;
                end
            end
            default: begin // out-of-range: hold low
                counter <= 3'd0;
                clk_out <= 1'b0;
            end
        endcase
    end
end

endmodule
