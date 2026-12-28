// PRBS generator and checker
module cvdp_prbs_gen #(
    parameter int CHECK_MODE = 0,
    parameter int POLY_LENGTH = 31,
    parameter int POLY_TAP = 3,
    parameter int WIDTH = 16
) (
    input  logic clk,
    input  logic rst, // synchronous active-high reset
    input  logic [WIDTH-1:0] data_in,
    output logic [WIDTH-1:0] data_out
);

    // parameter sanity
    initial begin
        if (POLY_TAP < 1) begin
            $error("POLY_TAP must be >= 1");
        end
        if (POLY_TAP > POLY_LENGTH) begin
            $error("POLY_TAP must be <= POLY_LENGTH");
        end
        if (WIDTH < 1) begin
            $error("WIDTH must be >= 1");
        end
    end

    // PRBS register state
    logic [POLY_LENGTH-1:0] prbs_reg;

    // combinational temporary registers for multi-bit generation
    logic [POLY_LENGTH-1:0] prbs_next_tmp;
    logic [WIDTH-1:0]        gen_bits;
    logic [WIDTH-1:0]        err_bits;
    logic                     feedback;

    integer i;

    // Generate expected bits by stepping LFSR WIDTH times (combinational view)
    // Use @* for better compatibility with different simulators
    logic [POLY_LENGTH-1:0] tmp_reg, next_tmp;
    integer j;

    always @* begin
        tmp_reg = prbs_reg;
        gen_bits = '0;
        err_bits = '0;
        feedback = 1'b0;

        for (i = 0; i < WIDTH; i = i + 1) begin
            // compute feedback (MSB xor tap) and form next state
            feedback = tmp_reg[POLY_LENGTH-1] ^ tmp_reg[POLY_TAP-1];
            for (j = 0; j < POLY_LENGTH-1; j = j + 1)
                next_tmp[j] = tmp_reg[j+1];
            next_tmp[POLY_LENGTH-1] = feedback;
            // output the current LSB as the generated bit (serial-out LSB-first),
            // but place it MSB-first on the bus so first-generated bit maps to data_out[WIDTH-1]
            gen_bits[WIDTH-1 - i] = tmp_reg[0];
            // advance tmp_reg for next generated bit
            tmp_reg = next_tmp;
            // compare with input bit for checker mode (MSB-first mapping)
            err_bits[WIDTH-1 - i] = data_in[WIDTH-1 - i] ^ gen_bits[WIDTH-1 - i];
        end

        prbs_next_tmp = tmp_reg;
    end

    // Sequential update
    always_ff @(posedge clk) begin
        if (rst) begin
            prbs_reg <= {POLY_LENGTH{1'b1}};
            data_out <= {WIDTH{1'b1}};
        end else begin
            prbs_reg <= prbs_next_tmp;
            if (CHECK_MODE == 0) begin
                // generator mode: output generated bits
                data_out <= gen_bits;
            end else begin
                // checker mode: output XOR between incoming data and expected PRBS
                data_out <= err_bits;
            end
        end
    end

endmodule
