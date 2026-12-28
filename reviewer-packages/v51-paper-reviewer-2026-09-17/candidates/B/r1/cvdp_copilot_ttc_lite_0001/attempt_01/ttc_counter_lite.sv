// ttc_counter_lite.sv
// verilator lint_off SYMRSVDWORD
module ttc_counter_lite (
    input  logic        clk,
    input  logic        reset,
    input  logic [3:0]  axi_addr,
    input  logic [31:0] axi_wdata,
    input  logic        axi_write_en,
    input  logic        axi_read_en,
    output logic [31:0] axi_rdata,
    output logic        interrupt
);

    // Registers
    logic [31:0] count_reg;
    logic [31:0] match_reg;
    logic [31:0] reload_reg;
    logic [31:0] control_reg; // bit0: enable, bit1: interval_mode, bit2: interrupt_enable
    logic [31:0] status_reg;  // bit0: interrupt status

    // Internal signals
    logic prev_match_eq;
    logic match_rising;
    logic interrupt_reg;

    // combinational match detection
    wire match_eq = (count_reg[15:0] == match_reg[15:0]);
    assign match_rising = (match_eq && !prev_match_eq);

    // Read logic (registered read)
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            axi_rdata <= 32'b0;
        end else begin
            if (axi_read_en) begin
                unique case (axi_addr)
                    4'h0: axi_rdata <= count_reg;     // Count register
                    4'h1: axi_rdata <= match_reg;     // Match value
                    4'h2: axi_rdata <= reload_reg;    // Reload value
                    4'h3: axi_rdata <= control_reg;   // Control
                    4'h4: axi_rdata <= status_reg;    // Status
                    default: axi_rdata <= 32'b0;
                endcase
            end
        end
    end

    // AXI write handling
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            match_reg    <= 32'b0;
            reload_reg   <= 32'b0;
            control_reg  <= 32'b0;
            status_reg   <= 32'b0;
        end else begin
            if (axi_write_en) begin
                unique case (axi_addr)
                    4'h1: match_reg   <= axi_wdata; // write match
                    4'h2: reload_reg  <= axi_wdata; // write reload
                    4'h3: control_reg <= axi_wdata & 32'h7; // only lower 3 bits valid
                    4'h4: begin
                        // writing to status clears interrupt status
                        status_reg[0] <= 1'b0;
                        interrupt_reg <= 1'b0;
                        // also clear match edge memory so new matches can be detected
                        prev_match_eq <= 1'b0;
                    end
                    default: ;
                endcase
            end
        end
    end

    // Match detection and counter logic
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            count_reg <= 32'b0;
            prev_match_eq <= 1'b0;
            interrupt_reg <= 1'b0;
            status_reg <= 32'b0;
        end else begin
            // update prev match equal for edge detection
            if (match_rising) begin
                prev_match_eq <= 1'b1;
            end else if (!match_eq) begin
                prev_match_eq <= 1'b0;
            end

            // Interrupt set on rising match if enabled
            if (match_rising && control_reg[2]) begin
                interrupt_reg <= 1'b1;
                status_reg[0] <= 1'b1;
            end

            // Counter behavior
            if (control_reg[0]) begin // enabled
                if (match_eq) begin
                    if (control_reg[1]) begin
                        // interval mode: reload
                        count_reg <= {16'b0, reload_reg[15:0]};
                    end else begin
                        // non-interval: hold at match value
                        count_reg <= {16'b0, match_reg[15:0]};
                    end
                end else begin
                    // normal increment
                    count_reg <= count_reg + 1;
                end
            end else begin
                // disabled: hold
                count_reg <= count_reg;
            end
        end
    end

    // Output interrupt
    assign interrupt = interrupt_reg;

endmodule
// verilator lint_on SYMRSVDWORD
