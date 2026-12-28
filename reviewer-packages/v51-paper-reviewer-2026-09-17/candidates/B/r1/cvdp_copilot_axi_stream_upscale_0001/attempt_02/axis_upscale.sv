// axis_upscale.sv
module axis_upscale(
    input  logic        clk,
    input  logic        resetn, // active-low synchronous reset

    input  logic        dfmt_enable,
    input  logic        dfmt_type,
    input  logic        dfmt_se,

    input  logic        s_axis_valid,
    input  logic [23:0] s_axis_data,
    output logic        s_axis_ready,

    output logic        m_axis_valid,
    output logic [31:0] m_axis_data,
    input  logic        m_axis_ready
);

// Single-register output stage (skid buffer): registered data and valid
logic        reg_valid;
logic [31:0] reg_data;

// Combinational formatted data from current slave input
logic [31:0] formatted_data;
logic [7:0]  fill_byte;

// Use explicit combinational always block for portability
always @* begin
    if (!dfmt_enable) begin
        fill_byte = 8'b0;
    end else begin
        if (dfmt_se) begin
            if (dfmt_type)
                fill_byte = {8{~s_axis_data[23]}};
            else
                fill_byte = {8{s_axis_data[23]}};
        end else begin
            fill_byte = 8'b0;
        end
    end
    formatted_data = {fill_byte, s_axis_data};
end

// Sequential register behavior: always present one registered output stage.
// No zero-cycle bypass — incoming beats are captured into the register and
// presented to the master on the next clock. If the register holds a beat and
// the master accepts (m_axis_ready), the register may be refilled from the
// slave in the same cycle.
always @(posedge clk) begin
    if (!resetn) begin
        reg_valid <= 1'b0;
        reg_data  <= 32'b0;
    end else begin
        if (reg_valid) begin
            if (m_axis_ready) begin
                // current output accepted; either capture new input this cycle or clear
                if (s_axis_valid) begin
                    reg_valid <= 1'b1;
                    reg_data  <= formatted_data;
                end else begin
                    reg_valid <= 1'b0;
                end
            end else begin
                // hold current output; cannot capture new input
                reg_valid <= 1'b1;
            end
        end else begin
            // register empty: capture if slave is presenting valid
            if (s_axis_valid) begin
                reg_valid <= 1'b1;
                reg_data  <= formatted_data;
            end else begin
                reg_valid <= 1'b0;
            end
        end
    end
end

// Combinational outputs driven from the registered stage.
// s_axis_ready: ready when register has space or will be freed by master this cycle.
always @* begin
    m_axis_valid = reg_valid;
    m_axis_data  = reg_data;
    s_axis_ready = (!reg_valid) || (reg_valid && m_axis_ready);
end

endmodule
