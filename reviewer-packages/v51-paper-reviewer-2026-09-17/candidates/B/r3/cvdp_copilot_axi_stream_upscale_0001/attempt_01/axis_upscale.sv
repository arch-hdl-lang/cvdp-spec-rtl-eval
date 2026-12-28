// axis_upscale.sv
module axis_upscale (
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

// Registered output stage (single pipeline register)
logic out_valid;
logic [31:0] out_data;

// Combinational formatter (used when capturing input)
function automatic logic [31:0] format_input (
    input logic [23:0] din,
    input logic dfmt_enable_i,
    input logic dfmt_type_i,
    input logic dfmt_se_i
);
    logic bit23;
    logic [7:0] extb;
    begin
        if (!dfmt_enable_i) begin
            // formatting disabled: zero-extend upper 8 bits
            format_input = {8'b0, din};
        end else begin
            // compute bit23 carry-forward (possibly inverted)
            bit23 = dfmt_type_i ? ~din[23] : din[23];
            // sign extend or zero-extend into upper 8 bits
            extb = dfmt_se_i ? {8{bit23}} : 8'b0;
            format_input = {extb, bit23, din[22:0]};
        end
    end
endfunction

// Ready logic: can accept when output buffer empty or being accepted this cycle
assign s_axis_ready = (~out_valid) || (out_valid && m_axis_ready);

// Output assignments
assign m_axis_valid = out_valid;
assign m_axis_data  = out_data;

// Sequential logic with synchronous active-low reset
always_ff @(posedge clk) begin
    if (!resetn) begin
        out_valid <= 1'b0;
        out_data  <= 32'b0;
    end else begin
        if (out_valid) begin
            if (m_axis_ready) begin
                // current output accepted; capture new data if present
                if (s_axis_valid) begin
                    out_data  <= format_input(s_axis_data, dfmt_enable, dfmt_type, dfmt_se);
                    out_valid <= 1'b1;
                end else begin
                    out_valid <= 1'b0;
                end
            end else begin
                // output held, do nothing
                out_valid <= out_valid;
            end
        end else begin
            // buffer empty: capture if input valid
            if (s_axis_valid) begin
                out_data  <= format_input(s_axis_data, dfmt_enable, dfmt_type, dfmt_se);
                out_valid <= 1'b1;
            end else begin
                out_valid <= 1'b0;
            end
        end
    end
end

endmodule
