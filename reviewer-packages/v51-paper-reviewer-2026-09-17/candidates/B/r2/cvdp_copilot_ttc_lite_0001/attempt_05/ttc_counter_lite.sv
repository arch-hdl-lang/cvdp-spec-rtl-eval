/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off SYMRSVDWORD */
// ttc_counter_lite.sv
// Lightweight timer/counter with AXI-Lite style register interface
module ttc_counter_lite(
    input        clk,
    input        reset,
    input  [3:0] axi_addr,
    input  [31:0] axi_wdata,
    input        axi_write_en,
    input        axi_read_en,
    output [31:0] axi_rdata,
    output        interrupt
);

    // Registers
    reg [31:0] count;
    reg [31:0] match_value;
    reg [31:0] reload_value;
    reg [31:0] control_reg; // bit0: enable, bit1: interval_mode, bit2: interrupt_enable
    reg        match_flag; // persistent until cleared by writing status register
    reg        clear_mask; // suppress immediate re-match for one cycle after clear

    // Internal signals
    wire [31:0] next_count;
    wire        match_event;

    // Extract control bits
    wire enable = control_reg[0];
    wire interval_mode = control_reg[1];
    wire interrupt_enable = control_reg[2];

    // Compute potential next count (increment)
    assign next_count = count + 32'd1;

    // Match event detection: when enabled, not already matched, and next_count lower16 equals match_value lower16
    assign match_event = enable && (!match_flag) && (next_count[15:0] == match_value[15:0]);

    // Combinational pending-clear view: a write to the status register
    // with bit0=1 in the same cycle should immediately clear the visible
    // status and interrupt outputs. Compute the pending clear signal here
    // so both read and interrupt outputs observe it combinationally.
    wire clear_status_pending = (axi_write_en && (axi_addr == 4'h4) && axi_wdata[0]);
    // status_view considers the registered match_flag but also an in-cycle
    // write-to-clear. Additionally, a recent cleared event suppresses
    // re-assertion of the match for one cycle via clear_mask (synchronous).
    wire status_view = match_flag && !clear_status_pending;

    // Interrupt output is asserted when match_flag is set and interrupt enable active,
    // but it also follows the pending clear immediately.
    assign interrupt = status_view && interrupt_enable;

    // AXI-Lite writes and counter logic (synchronous, async reset)
    // next_* temporaries so write-to-clear wins over a match that
    // would otherwise be scheduled in the same clock edge.
    reg [31:0] next_count_reg;
    reg        next_match_flag;
    reg        next_clear_mask;
    reg [31:0] next_match_value;
    reg [31:0] next_reload_value;
    reg [31:0] next_control_reg;

    /* verilator lint_off BLKSEQ */
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            count        <= 32'd0;
            match_value  <= 32'd0;
            reload_value <= 32'd0;
            control_reg  <= 32'd0;
            match_flag   <= 1'b0;
            clear_mask   <= 1'b0;
        end else begin
            // default next values are current ones
            next_count_reg     = count;
            next_match_flag    = match_flag;
            next_clear_mask    = clear_mask;
            next_match_value   = match_value;
            next_reload_value  = reload_value;
            next_control_reg   = control_reg;

            // Handle writes first into next_* (writes should take precedence)
            if (axi_write_en) begin
                case (axi_addr)
                    4'h1: next_match_value  = axi_wdata; // write match
                    4'h2: next_reload_value = axi_wdata; // write reload
                    4'h3: next_control_reg  = axi_wdata; // control bits
                    4'h4: begin // status register write: bit0 clears interrupt/status when written with 1
                             if (axi_wdata[0]) begin
                                 next_match_flag = 1'b0;
                                 next_clear_mask = 1'b1; // suppress immediate re-match for one cycle
                             end
                           end
                    default: ;
                endcase
            end

            // Deassert clear_mask if it was set in previous cycle and no new clear write
            if (clear_mask && !(axi_write_en && (axi_addr == 4'h4) && axi_wdata[0]))
                next_clear_mask = 1'b0;

            // Counter update and match handling
            if (enable) begin
                if (match_event && !clear_mask) begin
                    // A match has occurred on this cycle (suppressed if recently cleared)
                    next_match_flag = 1'b1;
                    if (interval_mode) begin
                        // Reload to reload_value (lower 16 bits used)
                        next_count_reg = {16'd0, reload_value[15:0]};
                    end else begin
                        // Hold at match value (lower 16 bits)
                        next_count_reg = {16'd0, match_value[15:0]};
                    end
                end else begin
                    // No match event; only increment if not matched (match_flag not set)
                    if (!match_flag)
                        next_count_reg = next_count; // use combinational next_count
                    else
                        next_count_reg = count; // hold when matched and not cleared
                end
            end else begin
                // timer disabled: hold count
                next_count_reg = count;
            end

            // Commit next values
            count        <= next_count_reg;
            match_value  <= next_match_value;
            reload_value <= next_reload_value;
            control_reg  <= next_control_reg;
            match_flag   <= next_match_flag;
            clear_mask   <= next_clear_mask;
        end
    end
    /* verilator lint_on BLKSEQ */

    // Combinational read data path. Status read reflects a concurrent
    // write-to-clear so a write that clears the interrupt will be
    // visible to a simultaneous read in the same cycle.
    assign axi_rdata = (axi_read_en) ?
                       ((axi_addr == 4'h0) ? {16'd0, count[15:0]} :
                        (axi_addr == 4'h1) ? match_value :
                        (axi_addr == 4'h2) ? reload_value :
                        (axi_addr == 4'h3) ? control_reg :
                        (axi_addr == 4'h4) ? {31'd0, status_view} : 32'd0)
                       : 32'd0;

endmodule
/* verilator lint_on SYMRSVDWORD */
/* verilator lint_on UNUSEDSIGNAL */
