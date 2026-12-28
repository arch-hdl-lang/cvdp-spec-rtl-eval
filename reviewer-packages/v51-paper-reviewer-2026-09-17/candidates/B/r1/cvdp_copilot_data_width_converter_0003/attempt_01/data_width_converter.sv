// data_width_converter.sv
// Concatenate four 32-bit inputs into a 128-bit output when four consecutive
// data_valid pulses are received. Asynchronous active-high reset.
module data_width_converter(
    input  logic        clk,
    input  logic        reset, // async active-high
    input  logic [31:0] data_in,
    input  logic        data_valid,

    output logic [127:0] o_data_out,
    output logic         o_data_out_valid
);

    // storage for received samples
    logic [31:0] samples [0:2]; // keep first 3, use data_in for 4th when forming output
    logic [1:0]  count; // 0..3 counts how many samples stored so far

    // sequential logic
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            samples[0] <= 32'b0;
            samples[1] <= 32'b0;
            samples[2] <= 32'b0;
            count      <= 2'd0;
            o_data_out <= 128'b0;
            o_data_out_valid <= 1'b0;
        end else begin
            o_data_out_valid <= 1'b0; // default: valid only when we produce output this cycle

            if (data_valid) begin
                if (count == 2'd3) begin
                    // we have already stored samples[0..2]; this data_in is 4th
                    o_data_out <= { samples[0], samples[1], samples[2], data_in };
                    o_data_out_valid <= 1'b1;
                    // prepare for next sequence
                    samples[0] <= 32'b0;
                    samples[1] <= 32'b0;
                    samples[2] <= 32'b0;
                    count <= 2'd0;
                end else begin
                    // store incoming sample at current index and advance
                    samples[count] <= data_in;
                    count <= count + 2'd1;
                end
            end
        end
    end

endmodule
