/// Data Bus Controller
/// - Two masters (m0, m1) -> single slave arbitration
/// - Ready/valid handshake; AFINITY chooses winner on same-cycle contention
/// - FIFO-less, first-come-first-served across cycles; one-cycle pipeline latency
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

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    ACCEPT = 2'd1,
    SEND = 2'd2
  } data_bus_controller_state_t;
  
  data_bus_controller_state_t state_r, state_next;
  
  logic [31:0] data_r;
  logic m0_prev;
  logic m1_prev;
  logic [1:0] q0_owner;
  logic [31:0] q0_data;
  logic [1:0] q1_owner;
  logic [31:0] q1_data;
  logic [31:0] choose_data;
  logic [1:0] choose_owner;
  logic [1:0] sending_owner;
  
  logic immediate_m0;
  assign immediate_m0 = m0_valid && !m1_valid || m0_valid && m1_valid && AFINITY == 0;
  logic immediate_m1;
  assign immediate_m1 = m1_valid && !m0_valid || m0_valid && m1_valid && AFINITY == 1;
  logic rise0;
  assign rise0 = m0_valid && !m0_prev;
  logic rise1;
  assign rise1 = m1_valid && !m1_prev;
  
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      state_r <= IDLE;
      data_r <= 0;
      m0_prev <= 1'b0;
      m1_prev <= 1'b0;
      q0_owner <= 0;
      q0_data <= 0;
      q1_owner <= 0;
      q1_data <= 0;
      choose_data <= 0;
      choose_owner <= 0;
      sending_owner <= 0;
    end else begin
      state_r <= state_next;
      // Master 0
      // advertised ready to m0
      // Master 1
      // advertised ready to m1
      // Slave
      // slave ready
      // driven when data available to slave
      // data to slave
      // Internal registers
      // delivery pipeline register
      // Track rising edges of master valids so we can enforce first-come-first-served
      // Small 2-entry arrival queue (owners: 0=none,1=m0,2=m1)
      // oldest
      // next
      // staging chosen transfer across the accept->send boundary
      // which master was chosen for the staged transfer (0=none,1=m0,2=m1)
      // owner currently being sent to slave
      // combinational helpers: current immediate-choice when no queued requests
      // detect rising edges (uses prev registers)
      // defaults for all states
      // forward slave's ready to masters only for the selected requester
      // If there is a queued oldest request, present ready only to that owner when slave is ready.
      // Accept on clock edge when slave is ready and either a queued request exists
      // or an immediate master is selected. We also update arrival queue on master valid rising edges
      // sequential acceptance/arrival handling happens in the default seq block
      // default sequential behavior: track valid rising edges and enqueue arrivals
      // track previous valid to detect rising edges (active in all states)
      m0_prev <= m0_valid;
      m1_prev <= m1_valid;
      // enqueue arrivals (but when both rise same cycle, follow AFINITY and do not enqueue loser)
      if (rise0 || rise1) begin
        if (rise0 && rise1) begin
          // simultaneous arrival: enqueue only winner per AFINITY
          if (AFINITY == 0) begin
            // m0 wins
            if (q0_owner == 0) begin
              q0_owner <= 1;
              q0_data <= m0_data;
            end else if (q1_owner == 0) begin
              q1_owner <= 1;
              q1_data <= m0_data;
            end
          end else if (q0_owner == 0) begin
            // m1 wins
            q0_owner <= 2;
            q0_data <= m1_data;
          end else if (q1_owner == 0) begin
            q1_owner <= 2;
            q1_data <= m1_data;
          end
        end else if (rise0) begin
          if (q0_owner == 0) begin
            q0_owner <= 1;
            q0_data <= m0_data;
          end else if (q1_owner == 0) begin
            q1_owner <= 1;
            q1_data <= m0_data;
          end
        end else if (rise1) begin
          if (q0_owner == 0) begin
            q0_owner <= 2;
            q0_data <= m1_data;
          end else if (q1_owner == 0) begin
            q1_owner <= 2;
            q1_data <= m1_data;
          end
        end
      end
      // If slave ready and we are accepting, capture the chosen owner/data into
      // staging registers (choose_owner/choose_data) and shift the queue.
      if (s_ready) begin
        if (q0_owner != 0) begin
          // select queued oldest
          choose_data <= q0_data;
          choose_owner <= q0_owner;
          // shift queue
          q0_owner <= q1_owner;
          q0_data <= q1_data;
          q1_owner <= 0;
          q1_data <= 0;
        end else if (m0_valid && immediate_m0) begin
          // no queued requests: accept immediate winner
          choose_data <= m0_data;
          choose_owner <= 1;
        end else if (m1_valid && immediate_m1) begin
          choose_data <= m1_data;
          choose_owner <= 2;
        end
      end
      unique case (state_r)
        ACCEPT: begin
          // data_r is written in ACCEPT stage (one-cycle latency)
          data_r <= choose_data;
          // record which master we are sending
          sending_owner <= choose_owner;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (s_ready && (q0_owner != 0 || m0_valid && immediate_m0 || m1_valid && immediate_m1)) state_next = ACCEPT;
      end
      ACCEPT: begin
        state_next = SEND;
      end
      SEND: begin
        if (s_valid && s_ready) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    m0_ready = 1'b0;
    m1_ready = 1'b0;
    s_valid = 1'b0;
    s_data = 0;
    unique case (state_r)
      IDLE: begin
        m0_ready = s_ready && (q0_owner == 1 || q0_owner == 0 && immediate_m0);
        m1_ready = s_ready && (q0_owner == 2 || q0_owner == 0 && immediate_m1);
      end
      ACCEPT: begin
      end
      SEND: begin
        // move to SEND next cycle
        s_valid = 1'b1;
        s_data = data_r;
        // forward slave ready to the master currently being sent
        m0_ready = s_ready && sending_owner == 1;
        m1_ready = s_ready && sending_owner == 2;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) rst_n |-> state_r < 3)
    else $fatal(1, "FSM ILLEGAL STATE: data_bus_controller.state_r = %0d", state_r);
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_ACCEPT: cover property (@(posedge clk) state_r == ACCEPT);
  _auto_reach_SEND: cover property (@(posedge clk) state_r == SEND);
  _auto_tr_IDLE_to_ACCEPT: cover property (@(posedge clk) state_r == IDLE && state_next == ACCEPT);
  _auto_tr_ACCEPT_to_SEND: cover property (@(posedge clk) state_r == ACCEPT && state_next == SEND);
  _auto_tr_SEND_to_IDLE: cover property (@(posedge clk) state_r == SEND && state_next == IDLE);
  // synopsys translate_on

endmodule

// Wait for slave to accept (handshake complete), then return to IDLE
