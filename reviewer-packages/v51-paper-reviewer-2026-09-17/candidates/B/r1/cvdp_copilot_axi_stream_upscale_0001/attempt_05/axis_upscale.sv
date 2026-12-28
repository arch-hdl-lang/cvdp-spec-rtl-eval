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

// accept flag must be declared before use in sequential blocks
logic accept;

// Combinational formatted data from current slave input
logic [31:0] formatted_data;
logic [7:0]  fill_byte;
// slave_modified holds the 24-bit input after optionally inverting bit 23
logic [23:0] slave_modified;

// Use explicit combinational always block for portability
always @* begin
    // default
    fill_byte = 8'b0;
    slave_modified = s_axis_data;

    if (dfmt_enable) begin
        // optionally invert MSB first (affects bit 23)
        if (dfmt_type)
            slave_modified[23] = ~s_axis_data[23];
        else
            slave_modified[23] = s_axis_data[23];

        // choose extension for upper byte
        if (dfmt_se)
            fill_byte = {8{slave_modified[23]}};
        else
            fill_byte = 8'b0;
    end

    formatted_data = {fill_byte, slave_modified};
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
        if (accept) begin
            // New input accepted this cycle: capture formatted data
            reg_valid <= 1'b1;
            reg_data  <= formatted_data;
        end else if (reg_valid && m_axis_ready) begin
            // Output accepted and no new input captured: clear the register
            reg_valid <= 1'b0;
        end else begin
            // Otherwise hold current state
            reg_valid <= reg_valid;
            reg_data  <= reg_data;
        end
    end
end

// Combinational outputs driven from the registered stage.
// Compute accept handshake from stable inputs to avoid races.
always @* begin
    // ready when register empty or when the register is full but the master
    // will accept this cycle (freeing space for a new beat).
    s_axis_ready = (!reg_valid) || (reg_valid && m_axis_ready);
    accept = s_axis_valid && s_axis_ready;

    m_axis_valid = reg_valid;
    m_axis_data  = reg_data;
end

// Update register on clock edge using the precomputed accept signal to avoid
// combinational feedback races between ready/valid and the register state.
// The behaviour is:
// - If an input is accepted (accept), capture formatted_data and mark valid.
// - Otherwise, if the output is accepted (reg_valid && m_axis_ready) and no
//   new input is accepted in the same cycle, clear the register.

endmodule
