// ttc_counter_lite.sv
// Lightweight timer/counter with simple AXI-Lite register interface.

/* verilator lint_off SYMRSVDWORD */
module ttc_counter_lite (
    input  logic        clk,
    input  logic        reset,         // active-high asynchronous reset
    input  logic [3:0]  axi_addr,
    input  logic [31:0] axi_wdata,
    input  logic        axi_write_en,
    input  logic        axi_read_en,
    output logic [31:0] axi_rdata,
    output logic        interrupt
);

    // Use only lower 16 bits for count/match/reload as specified.
    logic [15:0] count_r;
    logic [15:0] match_value_r;
    logic [15:0] reload_value_r;
    logic [2:0]  ctrl_r;     // bit0: enable, bit1: interval_mode, bit2: interrupt_enable
    logic        status_r;   // bit0: interrupt status
    logic        match_flag; // set when a match event occurs (edge)
    logic        prev_match; // previous cycle match condition for edge detect

    // Read-data register
    logic [31:0] axi_rdata_r;

    // Prevent unused-bit warnings for high bits of axi_wdata
    wire unused_wdata_hi = |axi_wdata[31:16];

    // Combinational match detection (lower 16 bits)
    wire match_now = (count_r == match_value_r);

    assign axi_rdata = axi_rdata_r;
    assign interrupt = status_r;

    // Sequential logic
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            count_r        <= 16'd0;
            match_value_r  <= 16'd0;
            reload_value_r <= 16'd0;
            ctrl_r         <= 3'd0;
            status_r       <= 1'b0;
            match_flag     <= 1'b0;
            prev_match     <= 1'b0;
            axi_rdata_r    <= 32'd0;
        end else begin
            // Dummy read of unused_wdata_hi to avoid removal
            if (unused_wdata_hi) begin
                // no-op
                match_flag <= match_flag;
            end

            // Handle writes
            if (axi_write_en) begin
                case (axi_addr)
                    4'h1: match_value_r  <= axi_wdata[15:0];
                    4'h2: reload_value_r <= axi_wdata[15:0];
                    4'h3: ctrl_r         <= axi_wdata[2:0];
                    4'h4: begin
                        // Writing to status clears interrupt status and match flag
                        status_r   <= 1'b0;
                        match_flag <= 1'b0;
                    end
                    default: ; // read-only or reserved
                endcase
            end

            // Match handling: detect rising-edge of equality while enabled to
            // produce a single match event. This avoids spurious matches at
            // reset when count and match_value are both zero.
            if (match_now && !prev_match && ctrl_r[0]) begin
                match_flag <= 1'b1;
                if (ctrl_r[2]) // interrupt_enable
                    status_r <= 1'b1;
            end
            // update previous-match sample
            prev_match <= match_now;

            // Counter operation
            if (ctrl_r[0]) begin // enabled
                if (match_now) begin
                    if (ctrl_r[1]) begin // interval_mode
                        count_r <= reload_value_r;
                    end else begin
                        // non-interval mode: hold at match value
                        count_r <= match_value_r;
                    end
                end else begin
                    count_r <= count_r + 16'd1;
                end
            end

            // Read handling: latch read data on read enable
            if (axi_read_en) begin
                case (axi_addr)
                    4'h0: axi_rdata_r <= {16'd0, count_r};
                    4'h1: axi_rdata_r <= {16'd0, match_value_r};
                    4'h2: axi_rdata_r <= {16'd0, reload_value_r};
                    4'h3: axi_rdata_r <= {29'd0, ctrl_r};
                    4'h4: axi_rdata_r <= {31'd0, status_r};
                    default: axi_rdata_r <= 32'd0;
                endcase
            end
        end
    end

endmodule
/* verilator lint_on SYMRSVDWORD */
