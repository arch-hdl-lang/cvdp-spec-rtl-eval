// cascaded_adder.sv
// Implements a cascaded adder with two-cycle latency (input register + output register)
module cascaded_adder #(
    parameter int IN_DATA_WIDTH = 16,
    parameter int IN_DATA_NS    = 4
) (
    input  logic                          clk,
    input  logic                          rst_n, // active-low asynchronous reset
    input  logic                          i_valid,
    input  logic [IN_DATA_WIDTH*IN_DATA_NS-1:0] i_data,
    output logic                          o_valid,
    output logic [IN_DATA_WIDTH + $clog2(IN_DATA_NS) - 1:0] o_data
);

    // Local width for the sum output
    localparam int OUT_WIDTH = IN_DATA_WIDTH + $clog2(IN_DATA_NS);

    // Stage 1 registers: capture input data and valid
    logic [IN_DATA_WIDTH*IN_DATA_NS-1:0] data_s1;
    logic                                valid_s1;

    // Combinational cascaded adder stage (operates on registered data_s1)
    logic [OUT_WIDTH-1:0] sum_comb;

    // Stage 2 registers: capture the combinational sum and valid
    // These are the outputs

    // Asynchronous reset: clear registers when rst_n is low
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_s1  <= '0;
            valid_s1 <= 1'b0;
            o_data   <= '0;
            o_valid  <= 1'b0;
        end else begin
            // Register input (first pipeline stage)
            data_s1  <= i_data;
            valid_s1 <= i_valid;

            // Register output (second pipeline stage)
            o_data  <= sum_comb;
            o_valid <= valid_s1;
        end
    end

    // Combinational accumulation over the registered data_s1
    // Cascaded add: add elements one by one into a running sum
    always_comb begin
        int unsigned i;
        sum_comb = '0;
        for (i = 0; i < IN_DATA_NS; i++) begin
            // Extract the i-th element from data_s1. We define element 0 as the least-significant chunk.
            logic [IN_DATA_WIDTH-1:0] elem;
            logic [OUT_WIDTH-1:0]    elem_ext;
            elem = data_s1[i*IN_DATA_WIDTH +: IN_DATA_WIDTH];
            elem_ext = {{(OUT_WIDTH-IN_DATA_WIDTH){1'b0}}, elem};
            sum_comb = sum_comb + elem_ext;
        end
    end

endmodule
