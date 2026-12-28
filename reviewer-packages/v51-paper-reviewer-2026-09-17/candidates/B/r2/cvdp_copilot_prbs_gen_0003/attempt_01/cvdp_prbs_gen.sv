// cvdp_prbs_gen.sv
// PRBS generator/checker
module cvdp_prbs_gen #(
    parameter int CHECK_MODE = 0,
    parameter int POLY_LENGTH = 31,
    parameter int POLY_TAP = 3,
    parameter int WIDTH = 16
) (
    input  logic                 clk,
    input  logic                 rst, // synchronous active-high
    input  logic [WIDTH-1:0]     data_in,
    output logic [WIDTH-1:0]    data_out
);
    // Internal LFSR state
    logic [POLY_LENGTH-1:0] lfsr_state;

    // No module-scope temporaries; locals used inside clocked process

    // Synchronous behavior
    always_ff @(posedge clk) begin
        if (rst) begin
            lfsr_state <= {POLY_LENGTH{1'b1}};
            data_out   <= {WIDTH{1'b1}};
        end else begin
            // Use automatic locals to build the stepped state and expected bits
            logic [POLY_LENGTH-1:0] local_tmp;
            logic [WIDTH-1:0]       local_expected;
            logic                    local_fb;
            int                      j;

            local_tmp = lfsr_state;
            for (j = 0; j < WIDTH; j++) begin
                local_expected[j] = local_tmp[0];
                local_fb = local_tmp[POLY_LENGTH-1] ^ local_tmp[POLY_TAP-1];
                local_tmp = {local_fb, local_tmp[POLY_LENGTH-1:1]};
            end

            // Update LFSR state (advanced by WIDTH steps)
            lfsr_state <= local_tmp;

            if (CHECK_MODE == 0) begin
                // Generator mode: output the generated sequence
                data_out <= local_expected;
            end else begin
                // Checker mode: compare input with expected PRBS and flag differences
                data_out <= data_in ^ local_expected;
            end
        end
    end

endmodule
