// bcd_counter.sv
// 24-hour BCD clock: hh:mm:ss (00:00:00 to 23:59:59)
// Asynchronous active-high reset; increments on posedge clk.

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

    // Internal BCD registers
    logic [3:0] r_ms_hr;
    logic [3:0] r_ls_hr;
    logic [3:0] r_ms_min;
    logic [3:0] r_ls_min;
    logic [3:0] r_ms_sec;
    logic [3:0] r_ls_sec;

    // Drive outputs
    assign ms_hr  = r_ms_hr;
    assign ls_hr  = r_ls_hr;
    assign ms_min = r_ms_min;
    assign ls_min = r_ls_min;
    assign ms_sec = r_ms_sec;
    assign ls_sec = r_ls_sec;

    // Asynchronous reset, synchronous increments on clk
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            r_ms_hr  <= 4'd0;
            r_ls_hr  <= 4'd0;
            r_ms_min <= 4'd0;
            r_ls_min <= 4'd0;
            r_ms_sec <= 4'd0;
            r_ls_sec <= 4'd0;
        end else begin
            // Seconds units
            if (r_ls_sec == 4'd9) begin
                r_ls_sec <= 4'd0;
                // Seconds tens
                if (r_ms_sec == 4'd5) begin
                    r_ms_sec <= 4'd0;
                    // Increment minutes units
                    if (r_ls_min == 4'd9) begin
                        r_ls_min <= 4'd0;
                        // Minutes tens
                        if (r_ms_min == 4'd5) begin
                            r_ms_min <= 4'd0;
                            // Increment hours
                            // If currently 23, roll to 00
                            if (r_ms_hr == 4'd2 && r_ls_hr == 4'd3) begin
                                r_ms_hr <= 4'd0;
                                r_ls_hr <= 4'd0;
                            end else begin
                                // Increment hour units with respect to tens limit
                                if (r_ls_hr == 4'd9) begin
                                    r_ls_hr <= 4'd0;
                                    r_ms_hr <= r_ms_hr + 4'd1;
                                end else begin
                                    // Prevent invalid units when ms_hr == 2 (max 3), but the 23 check above handles the 2/3 boundary.
                                    r_ls_hr <= r_ls_hr + 4'd1;
                                end
                            end
                        end else begin
                            r_ms_min <= r_ms_min + 4'd1;
                        end
                    end else begin
                        r_ls_min <= r_ls_min + 4'd1;
                    end
                end else begin
                    r_ms_sec <= r_ms_sec + 4'd1;
                end
            end else begin
                r_ls_sec <= r_ls_sec + 4'd1;
            end
        end
    end

endmodule
