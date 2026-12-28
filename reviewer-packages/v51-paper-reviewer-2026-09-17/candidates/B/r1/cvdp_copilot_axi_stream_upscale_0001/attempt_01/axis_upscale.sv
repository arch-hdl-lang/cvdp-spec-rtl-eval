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

// Capture condition: when stage empty and input valid and cannot forward immediately
// Forward happens immediately (combinational) when stage empty and downstream ready.
wire capture = (!reg_valid) && s_axis_valid && (!m_axis_ready);

always @(posedge clk) begin
    if (!resetn) begin
        reg_valid <= 1'b0;
        reg_data  <= 32'b0;
    end else begin
        // release if stage occupied and master accepts
        if (reg_valid && m_axis_ready) begin
            reg_valid <= 1'b0;
        end else if (!reg_valid && capture) begin
            reg_valid <= 1'b1;
            reg_data  <= formatted_data;
        end
        // else retain
    end
end

// Output valid and data: present registered data if occupied, otherwise present current input
// While reset asserted (active low), hold outputs at known value (zeros)
always @* begin
    if (!resetn) begin
        m_axis_valid = 1'b0;
        m_axis_data  = 32'b0;
        s_axis_ready = 1'b0;
    end else begin
        // m_axis_valid: either we have a registered beat or current input is valid
        m_axis_valid = reg_valid || s_axis_valid;
        // choose data: priority to register
        if (reg_valid)
            m_axis_data = reg_data;
        else
            m_axis_data = formatted_data;

        // s_axis_ready: we can accept when register empty (and capture will either store or be forwarded)
        // If register empty, we are ready. If register full, only ready when master accepts (to free space).
        s_axis_ready = (!reg_valid) || (m_axis_ready && reg_valid);
        // Simplify: if reg_valid==0 -> ready; else ready only if m_axis_ready
        // Above expression matches that behavior: when reg_valid==1 and m_axis_ready==1 ready=1
    end
end

endmodule
