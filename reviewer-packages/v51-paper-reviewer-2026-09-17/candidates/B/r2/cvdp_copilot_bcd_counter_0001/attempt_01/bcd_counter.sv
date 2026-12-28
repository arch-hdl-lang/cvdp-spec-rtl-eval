// BCD 24-hour clock counter
module bcd_counter (
    input  logic clk,
    input  logic rst,
    output logic [3:0] ms_hr,
    output logic [3:0] ls_hr,
    output logic [3:0] ms_min,
    output logic [3:0] ls_min,
    output logic [3:0] ms_sec,
    output logic [3:0] ls_sec
);

// Registers hold the BCD digits
always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        ms_hr  <= 4'd0;
        ls_hr  <= 4'd0;
        ms_min <= 4'd0;
        ls_min <= 4'd0;
        ms_sec <= 4'd0;
        ls_sec <= 4'd0;
    end else begin
        // Seconds units
        if (ls_sec == 4'd9) begin
            ls_sec <= 4'd0;
            // Seconds tens
            if (ms_sec == 4'd5) begin
                ms_sec <= 4'd0;
                // Minutes units
                if (ls_min == 4'd9) begin
                    ls_min <= 4'd0;
                    // Minutes tens
                    if (ms_min == 4'd5) begin
                        ms_min <= 4'd0;
                        // Hours increment
                        if (ms_hr == 4'd2 && ls_hr == 4'd3) begin
                            // Roll over after 23 -> 00
                            ms_hr <= 4'd0;
                            ls_hr <= 4'd0;
                        end else begin
                            // Increment least significant hour digit with proper BCD limit
                            if ( (ms_hr == 4'd2 && ls_hr == 4'd3) ) begin
                                // handled above, keep for clarity
                                ls_hr <= 4'd0;
                                ms_hr <= 4'd0;
                            end else begin
                                // Determine ls_hr limit depending on ms_hr
                                if ( (ms_hr == 4'd2 && ls_hr == 4'd3) ) begin
                                    ls_hr <= 4'd0;
                                    ms_hr <= ms_hr + 4'd1;
                                end else if ( (ms_hr == 4'd2 && ls_hr == 4'd9) || (ms_hr != 4'd2 && ls_hr == 4'd9) ) begin
                                    // In normal cases ls_hr rolls from 9->0 and ms_hr increments
                                    ls_hr <= 4'd0;
                                    ms_hr <= ms_hr + 4'd1;
                                end else begin
                                    // Normal increment of ls_hr
                                    // But enforce max of 3 when ms_hr == 2
                                    if (ms_hr == 4'd2 && ls_hr == 4'd3) begin
                                        ls_hr <= 4'd0;
                                        ms_hr <= 4'd0;
                                    end else if (ms_hr == 4'd2 && ls_hr == 4'd2) begin
                                        ls_hr <= ls_hr + 4'd1;
                                    end else begin
                                        if (ls_hr == 4'd9) begin
                                            ls_hr <= 4'd0;
                                            ms_hr <= ms_hr + 4'd1;
                                        end else begin
                                            ls_hr <= ls_hr + 4'd1;
                                        end
                                    end
                                end
                            end
                        end
                    end else begin
                        ms_min <= ms_min + 4'd1;
                    end
                end else begin
                    ls_min <= ls_min + 4'd1;
                end
            end else begin
                ms_sec <= ms_sec + 4'd1;
            end
        end else begin
            ls_sec <= ls_sec + 4'd1;
        end
    end
end

endmodule
