// moving_average.sv
// Computes integer moving average of last 8 unsigned 12-bit samples.
module moving_average(
    input  logic        clk,
    input  logic        reset,    // synchronous active-high reset
    input  logic [11:0] data_in,
    output logic [11:0] data_out
);

// Unpacked buffer implemented as individual regs to avoid array syntax issues
logic [11:0] buf0, buf1, buf2, buf3, buf4, buf5, buf6, buf7;
logic [2:0]  ptr;    // index 0..7
logic [3:0]  count;  // number of valid samples, capped at 8
logic [15:0] sum;    // enough to hold 8 * 12-bit max (32760)

// temporary next-sum value and oldest sample
logic [15:0] next_sum;
logic [11:0] oldest;

// compute oldest combinationally based on pointer
always_comb begin
    unique case (ptr)
        3'd0: oldest = buf0;
        3'd1: oldest = buf1;
        3'd2: oldest = buf2;
        3'd3: oldest = buf3;
        3'd4: oldest = buf4;
        3'd5: oldest = buf5;
        3'd6: oldest = buf6;
        3'd7: oldest = buf7;
        default: oldest = 12'd0;
    endcase
end

// compute next_sum combinationally to avoid blocking assigns in sequential block
always_comb begin
    next_sum = sum - {4'd0, oldest} + {4'd0, data_in};
end

always_ff @(posedge clk) begin
    if (reset) begin
        buf0     <= 12'd0;
        buf1     <= 12'd0;
        buf2     <= 12'd0;
        buf3     <= 12'd0;
        buf4     <= 12'd0;
        buf5     <= 12'd0;
        buf6     <= 12'd0;
        buf7     <= 12'd0;
        ptr      <= 3'd0;
        count    <= 4'd0;
        sum      <= 16'd0;
        data_out <= 12'd0;
    end else begin
        // update sum with precomputed next_sum
        sum <= next_sum;

        // write new sample into buffer slot indicated by ptr
        case (ptr)
            3'd0: buf0 <= data_in;
            3'd1: buf1 <= data_in;
            3'd2: buf2 <= data_in;
            3'd3: buf3 <= data_in;
            3'd4: buf4 <= data_in;
            3'd5: buf5 <= data_in;
            3'd6: buf6 <= data_in;
            3'd7: buf7 <= data_in;
            default: ;
        endcase

        ptr <= ptr + 3'd1;
        if (count < 4'd8)
            count <= count + 4'd1;

        // output integer average: divide by 8 via selecting bits [14:3]
        // next_sum[14:3] yields the integer division by 8 as a 12-bit value
        data_out <= next_sum[14:3];
    end
end

endmodule
