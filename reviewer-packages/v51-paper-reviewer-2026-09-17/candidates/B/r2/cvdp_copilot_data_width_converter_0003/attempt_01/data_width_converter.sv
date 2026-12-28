module data_width_converter (
    input  logic         clk,
    input  logic         reset, // asynchronous active-high
    input  logic [31:0]  data_in,
    input  logic         data_valid,
    output logic [127:0] o_data_out,
    output logic         o_data_out_valid
);

    // internal buffer and counter
    logic [127:0] buffer_reg;
    logic [1:0]   count_reg;

    // sequential logic with asynchronous reset
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            buffer_reg       <= 128'd0;
            count_reg        <= 2'd0;
            o_data_out       <= 128'd0;
            o_data_out_valid <= 1'b0;
        end else begin
            o_data_out_valid <= 1'b0; // default: deassert unless we produce output this cycle

            if (data_valid) begin
                // shift left by 32 and append new 32-bit word at LSB
                logic [127:0] next_buf;
                next_buf = (buffer_reg << 32) | {96'd0, data_in};

                if (count_reg == 2'd3) begin
                    // this is the 4th valid word: produce output
                    o_data_out       <= next_buf;
                    o_data_out_valid <= 1'b1;

                    // clear internal state for next aggregation
                    buffer_reg <= 128'd0;
                    count_reg  <= 2'd0;
                end else begin
                    // accumulate
                    buffer_reg <= next_buf;
                    count_reg  <= count_reg + 2'd1;
                end
            end
        end
    end

endmodule
