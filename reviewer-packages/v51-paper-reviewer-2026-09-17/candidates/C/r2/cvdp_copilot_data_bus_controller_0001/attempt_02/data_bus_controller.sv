module data_bus_controller #(
  parameter int AFINITY = 0
) (
  input logic clk,
  input logic rst_n,
  output logic m0_ready,
  input logic m0_valid,
  input logic [31:0] m0_data,
  output logic m1_ready,
  input logic m1_valid,
  input logic [31:0] m1_data,
  input logic s_ready,
  output logic s_valid,
  output logic [31:0] s_data
);

  // Internal registers: two-stage queue to achieve 1-cycle latency
  logic pending;
  // transaction accepted this cycle, will be presented next
  logic send;
  // presenting to slave this cycle (s_valid)
  logic [31:0] data_r;
  // captured data
  // Combinational outputs
  logic masters_ready;
  assign masters_ready = s_ready && !pending && !send;
  assign m0_ready = masters_ready;
  assign m1_ready = masters_ready;
  assign s_valid = send;
  assign s_data = data_r;
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      data_r <= 0;
      pending <= 0;
      send <= 0;
    end else begin
      // Clear the send/pending when slave accepts the presented transaction
      if (send && s_ready) begin
        send <= 1'b0;
        pending <= 1'b0;
      end else begin
        // Move pending into send stage (1-cycle latency)
        send <= pending;
        // Accept new transaction only when no transaction is pending or being sent
        if (!pending && !send && masters_ready) begin
          // Both masters drive: use AFINITY to pick one
          if (m0_valid && m1_valid) begin
            if (AFINITY == 0) begin
              pending <= 1'b1;
              data_r <= m0_data;
            end else begin
              pending <= 1'b1;
              data_r <= m1_data;
            end
          end else if (m0_valid) begin
            pending <= 1'b1;
            data_r <= m0_data;
          end else if (m1_valid) begin
            pending <= 1'b1;
            data_r <= m1_data;
          end else begin
            // no new accept
            pending <= pending;
          end
        end else begin
          // keep pending as-is (either already set, or not ready)
          pending <= pending;
        end
      end
    end
  end

endmodule

