// Data width converter: collects four 32-bit samples into one 128-bit word.
module data_width_converter (
    input  logic        clk,
    input  logic        reset,          // asynchronous active-high reset
    input  logic [31:0] data_in,
    input  logic        data_valid,
    output logic [127:0] o_data_out,
    output logic        o_data_out_valid
);

    // Internal accumulation buffer and sample counter
    logic [127:0] buffer;
    logic [1:0]   count; // counts 0..3 valid samples collected

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            buffer <= '0;
            count <= 2'd0;
            o_data_out <= '0;
            o_data_out_valid <= 1'b0;
        end else begin
            // Default: no valid output this cycle
            o_data_out_valid <= 1'b0;

            if (data_valid) begin
                if (count == 2'd3) begin
                    // This is the 4th consecutive valid sample: form output
                    o_data_out <= (buffer << 32) | {{96{1'b0}}, data_in};
                    o_data_out_valid <= 1'b1;
                    // Prepare for next group
                    buffer <= '0;
                    count <= 2'd0;
                end else begin
                    // Accumulate sample: shift previous samples up and append new at LSB
                    buffer <= (buffer << 32) | {{96{1'b0}}, data_in};
                    count <= count + 1'b1;
                end
            end else begin
                // Non-consecutive input: clear partial accumulation
                buffer <= '0;
                count <= 2'd0;
            end
        end
    end

endmodule
