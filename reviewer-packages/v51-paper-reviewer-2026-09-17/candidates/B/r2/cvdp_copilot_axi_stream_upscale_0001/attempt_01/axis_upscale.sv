// axis_upscale.sv
// AXI Stream upsizer: 24-bit -> 32-bit with optional formatting
module axis_upscale(
    input  logic        clk,
    input  logic        resetn,

    input  logic        dfmt_enable,
    input  logic        dfmt_type,
    input  logic        dfmt_se,

    input  logic        s_axis_valid,
    input  logic [23:0] s_axis_data,
    input  logic        m_axis_ready,

    output logic        s_axis_ready,
    output logic        m_axis_valid,
    output logic [31:0] m_axis_data
);

    // Registered output stage
    logic        reg_valid;
    logic [31:0] reg_data;

    // Combinational formatting of input data (sampled when accepted)
    logic bit23;
    logic fwd_bit;
    logic [7:0] upper8;
    logic [31:0] formatted;

    assign bit23 = s_axis_data[23];

    always_comb begin
        // defaults to avoid inferred latches
        fwd_bit  = 1'b0;
        upper8   = 8'b0;
        formatted = {8'b0, s_axis_data};

        if (dfmt_enable) begin
            // dfmt_type: 1 -> inverted MSB forwarded, 0 -> MSB forwarded
            fwd_bit = dfmt_type ? ~bit23 : bit23;
            // dfmt_se: 1 -> replicate forwarded bit into bits [31:24], 0 -> zero extend
            upper8 = dfmt_se ? {8{fwd_bit}} : 8'b0;
            // Place forwarded bit into bit 23, lower bits unchanged
            formatted = {upper8, fwd_bit, s_axis_data[22:0]};
        end
    end

    // Ready/valid handshake logic (one-register pipeline)
    assign s_axis_ready = (!reg_valid) || (reg_valid && m_axis_ready);
    assign m_axis_valid = reg_valid;
    assign m_axis_data  = reg_data;

    // Accept signals
    logic accept_in;
    logic accept_out;
    assign accept_in = s_axis_valid && s_axis_ready;
    assign accept_out = m_axis_ready && reg_valid;

    // Sequential register stage with synchronous active-low reset
    always_ff @(posedge clk) begin
        if (!resetn) begin
            reg_valid <= 1'b0;
            reg_data  <= 32'b0;
        end else begin
            if (accept_in) begin
                reg_data <= formatted;
                reg_valid <= 1'b1;
            end else if (accept_out) begin
                reg_valid <= 1'b0;
            end
            // otherwise hold
        end
    end

endmodule
