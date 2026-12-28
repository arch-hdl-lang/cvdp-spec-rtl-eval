// Top-level pulse synchronizers used for cross-domain request transfer
/// Glitch-free clock mux: switches between clk1 and clk2 without overlap.
module glitch_free_mux (
  input logic clk1,
  input logic clk2,
  input logic sel,
  input logic rst_n,
  output logic clkout
);

  // Local state: per-clock enables and sampled sel per-domain
  // control enables: initialize under reset so clkout is deterministic
  // Start with clk1 enabled and clk2 disabled after reset (assumes sel==0 default).
  // Use simulation initializer so signals are deterministic without introducing
  // cross-domain async-reset RDC hazards. The external rst_n still forces
  // clkout low while asserted via the comb block below.
  logic clk1_en = 1'b1;
  logic clk2_en = 1'b0;
  // per-domain registered outputs driven only by their clock domain
  logic clkout1_r = 1'b0;
  logic clkout2_r = 1'b0;
  // sel synchronizers (2-stage) per clock domain
  logic sel1_d1 = 1'b0;
  logic sel1_d2 = 1'b0;
  logic sel2_d1 = 1'b0;
  logic sel2_d2 = 1'b0;
  // one-cycle request pulses generated in source domain when a disable occurs
  logic req_clk2_pulse_src = 1'b0;
  logic req_clk1_pulse_src = 1'b0;
  // pulses received in destination domain (from synchronizers)
  logic req_clk2_pulse_dst;
  logic req_clk1_pulse_dst;
  // default comb output: select the active domain's registered output or reset
  always_comb begin
    if (!rst_n) begin
      clkout = 1'b0;
    end else if (clk1_en) begin
      clkout = clkout1_r;
    end else if (clk2_en) begin
      clkout = clkout2_r;
    end else begin
      clkout = 1'b0;
    end
  end
  // Seq block sampled on clk1 rising: sample sel, handle disable/enable and emit pulse
  always_ff @(posedge clk1) begin
    // shift-register synchronizer for sel into clk1 domain
    sel1_d1 <= sel;
    sel1_d2 <= sel1_d1;
    // default: clear source pulse
    req_clk2_pulse_src <= 1'b0;
    // Drive domain-local output and handle disable/enable request on this clk1 edge
    if (clk1_en) begin
      if (sel1_d2) begin
        // disable clk1 on this rising edge and immediately clear domain output
        clk1_en <= 1'b0;
        clkout1_r <= 1'b0;
        req_clk2_pulse_src <= 1'b1;
      end else begin
        // normal active clock: set domain output high on rising edge
        clkout1_r <= 1'b1;
      end
    end else if (req_clk1_pulse_dst) begin
      // when disabled, if a request from the other domain arrives to enable us,
      // enable and set domain output high on this rising edge
      clk1_en <= 1'b1;
      clkout1_r <= 1'b1;
    end
  end
  // Seq block sampled on clk2 rising: sample sel, handle disable/enable and emit pulse
  always_ff @(posedge clk2) begin
    sel2_d1 <= sel;
    sel2_d2 <= sel2_d1;
    req_clk1_pulse_src <= 1'b0;
    // Drive domain-local output and handle disable/enable requests on this clk2 edge
    if (clk2_en) begin
      if (!sel2_d2) begin
        // disable clk2 on this rising edge and immediately clear domain output
        clk2_en <= 1'b0;
        clkout2_r <= 1'b0;
        req_clk1_pulse_src <= 1'b1;
      end else begin
        // normal active clock: set domain output high on rising edge
        clkout2_r <= 1'b1;
      end
    end else if (req_clk2_pulse_dst) begin
      // when disabled, if a request from the other domain arrives to enable us,
      // enable and set domain output high on this rising edge
      clk2_en <= 1'b1;
      clkout2_r <= 1'b1;
    end
  end
  // In clk1 domain, handle falling edges to clear domain output when active
  always_ff @(negedge clk1) begin
    if (clk1_en) begin
      clkout1_r <= 1'b0;
    end
  end
  // In clk2 domain, handle falling edges to clear domain output when active
  always_ff @(negedge clk2) begin
    if (clk2_en) begin
      clkout2_r <= 1'b0;
    end
  end
  // Instantiate pulse synchronizers for the cross-domain requests
  Req12 sync12 (
    .src_clk(clk1),
    .dst_clk(clk2),
    .rst(rst_n),
    .data_in(req_clk2_pulse_src),
    .data_out(req_clk2_pulse_dst)
  );
  Req21 sync21 (
    .src_clk(clk2),
    .dst_clk(clk1),
    .rst(rst_n),
    .data_in(req_clk1_pulse_src),
    .data_out(req_clk1_pulse_dst)
  );

endmodule

// Top-level pulse synchronizers used for cross-domain request transfer
module Req12 #(
  parameter int STAGES = 3
) (
  input logic src_clk,
  input logic dst_clk,
  input logic rst,
  input logic data_in,
  output logic data_out
);

  // Handshake synchronizer (3 stages, src_clk → dst_clk)
  logic data_reg;
  logic req_src, ack_src;
  logic req_sync [0:STAGES-1];  // req synchronized to dst_clk
  logic ack_sync [0:STAGES-1];  // ack synchronized to src_clk
  logic ack_dst;
  
  // Source domain (src_clk): latch data, manage req/ack
  always_ff @(posedge src_clk) begin
    if (!rst) begin
      req_src <= 1'b0;
      data_reg <= '0;
    end else if (data_in !== data_reg && req_src == ack_src) begin
      data_reg <= data_in;
      req_src <= ~req_src;
    end
  end
  
  // Synchronize req into dst_clk
  always_ff @(posedge dst_clk) begin
    if (!rst) begin
      for (int i = 0; i < STAGES; i++) req_sync[i] <= 1'b0;
      ack_dst <= 1'b0;
    end else begin
      req_sync[0] <= req_src;
      for (int i = 1; i < STAGES; i++) req_sync[i] <= req_sync[i-1];
      ack_dst <= req_sync[STAGES-1];
    end
  end
  
  // Synchronize ack back into src_clk
  always_ff @(posedge src_clk) begin
    if (!rst) begin
      for (int i = 0; i < STAGES; i++) ack_sync[i] <= 1'b0;
    end else begin
      ack_sync[0] <= ack_dst;
      for (int i = 1; i < STAGES; i++) ack_sync[i] <= ack_sync[i-1];
    end
  end
  
  assign ack_src = ack_sync[STAGES-1];
  assign data_out = data_reg;

endmodule

module Req21 #(
  parameter int STAGES = 3
) (
  input logic src_clk,
  input logic dst_clk,
  input logic rst,
  input logic data_in,
  output logic data_out
);

  // Handshake synchronizer (3 stages, src_clk → dst_clk)
  logic data_reg;
  logic req_src, ack_src;
  logic req_sync [0:STAGES-1];  // req synchronized to dst_clk
  logic ack_sync [0:STAGES-1];  // ack synchronized to src_clk
  logic ack_dst;
  
  // Source domain (src_clk): latch data, manage req/ack
  always_ff @(posedge src_clk) begin
    if (!rst) begin
      req_src <= 1'b0;
      data_reg <= '0;
    end else if (data_in !== data_reg && req_src == ack_src) begin
      data_reg <= data_in;
      req_src <= ~req_src;
    end
  end
  
  // Synchronize req into dst_clk
  always_ff @(posedge dst_clk) begin
    if (!rst) begin
      for (int i = 0; i < STAGES; i++) req_sync[i] <= 1'b0;
      ack_dst <= 1'b0;
    end else begin
      req_sync[0] <= req_src;
      for (int i = 1; i < STAGES; i++) req_sync[i] <= req_sync[i-1];
      ack_dst <= req_sync[STAGES-1];
    end
  end
  
  // Synchronize ack back into src_clk
  always_ff @(posedge src_clk) begin
    if (!rst) begin
      for (int i = 0; i < STAGES; i++) ack_sync[i] <= 1'b0;
    end else begin
      ack_sync[0] <= ack_dst;
      for (int i = 1; i < STAGES; i++) ack_sync[i] <= ack_sync[i-1];
    end
  end
  
  assign ack_src = ack_sync[STAGES-1];
  assign data_out = data_reg;

endmodule

