/// Data Bus Controller
/// - Two masters (m0, m1) -> single slave arbitration
/// - Ready/valid handshake; AFINITY chooses winner on same-cycle contention
/// - FIFO-less, first-come-first-served across cycles; one-cycle pipeline latency
module data_bus_controller #(
  parameter int AFINITY = 0
) (
  input logic clk,
  input logic rst_n,
  output logic m0_read,
  input logic m0_valid,
  input logic [31:0] m0_data,
  output logic m1_read,
  input logic m1_valid,
  input logic [31:0] m1_data,
  input logic s_read,
  output logic s_valid,
  output logic [31:0] s_data
);

  typedef enum logic [0:0] {
    IDLE = 1'd0,
    SEND = 1'd1
  } data_bus_controller_state_t;
  
  data_bus_controller_state_t state_r, state_next;
  
  logic [31:0] data_r;
  
  logic m0_wins;
  assign m0_wins = m0_valid && !m1_valid || m0_valid && m1_valid && AFINITY == 0;
  logic m1_wins;
  assign m1_wins = m1_valid && !m0_valid || m0_valid && m1_valid && AFINITY == 1;
  
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      state_r <= IDLE;
      data_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Master 0
          // advertised ready to m0
          // Master 1
          // advertised ready to m1
          // Slave
          // slave ready
          // driven when data available to slave
          // data to slave
          // Internal registers
          // defaults for all states
          // Determine which master would be granted if it and slave are ready
          // forward slave's ready to masters only for the selected requester
          // Accept on clock edge when selected master sees ready and asserts valid
          if (m0_valid && m0_read) begin
            data_r <= m0_data;
          end else if (m1_valid && m1_read) begin
            data_r <= m1_data;
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (m0_valid && m0_read || m1_valid && m1_read) state_next = SEND;
      end
      SEND: begin
        if (s_valid && s_read) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    m0_read = 1'b0;
    m1_read = 1'b0;
    s_valid = 1'b0;
    s_data = 0;
    unique case (state_r)
      IDLE: begin
        m0_read = s_read && m0_wins;
        m1_read = s_read && m1_wins;
      end
      SEND: begin
        s_valid = 1'b1;
        s_data = data_r;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_SEND: cover property (@(posedge clk) state_r == SEND);
  _auto_tr_IDLE_to_SEND: cover property (@(posedge clk) state_r == IDLE && state_next == SEND);
  _auto_tr_SEND_to_IDLE: cover property (@(posedge clk) state_r == SEND && state_next == IDLE);
  // synopsys translate_on

endmodule

// Wait for slave to accept (handshake complete), then return to IDLE
