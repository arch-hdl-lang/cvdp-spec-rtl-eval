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
  // sel synchronizers (2-stage) per clock domain
  // sel synchronizers (2-stage) per clock domain
  logic sel1_d1 = 1'b0;
  logic sel1_d2 = 1'b0;
  logic sel2_d1 = 1'b0;
  logic sel2_d2 = 1'b0;
  // one-cycle request pulses generated in source domain when a disable occurs
  // one-cycle request pulses generated in source domain when a disable occurs
  logic req_clk2_pulse_src = 1'b0;
  logic req_clk1_pulse_src = 1'b0;
  // pulses received in destination domain (from synchronizers)
  logic req_clk2_pulse_dst;
  logic req_clk1_pulse_dst;
  // default comb output: gated clocks (mutually exclusive by protocol)
  always_comb begin
    if (!rst_n) begin
      clkout = 1'b0;
    end else begin
      clkout = clk1 && clk1_en || clk2 && clk2_en;
    end
  end
  // Seq block sampled on clk1 edges: sample sel, handle disable/enable and emit pulse
  always_ff @(posedge clk1) begin
    // shift-register synchronizer for sel into clk1 domain
    sel1_d1 <= sel;
    sel1_d2 <= sel1_d1;
    // default: clear source pulse
    req_clk2_pulse_src <= 1'b0;
    // If currently running on clk1 and sel requests clk2, disable clk1 at this clk1 edge
    if (clk1_en) begin
      if (sel1_d2) begin
        clk1_en <= 1'b0;
        // disable clk1 on first clk1 rising after sel change
        req_clk2_pulse_src <= 1'b1;
      end
    end
    // request clk2 enable in clk2 domain
    // When clk1 is not enabled we do not locally enable it based on sel.
    // Enabling is performed only in response to a synchronized request
    // coming from the other clock domain (req_clk1_pulse_dst) to avoid
    // cross-domain races. This preserves the "disable on source edge,
    // enable on destination edge" ordering required for glitch-free
    // switching.
  end
  // Seq block sampled on clk2 edges: sample sel, handle disable/enable and emit pulse
  always_ff @(posedge clk2) begin
    sel2_d1 <= sel;
    sel2_d2 <= sel2_d1;
    req_clk1_pulse_src <= 1'b0;
    if (clk2_en) begin
      if (!sel2_d2) begin
        clk2_en <= 1'b0;
        req_clk1_pulse_src <= 1'b1;
      end
    end
    // When clk2 is not enabled we do not locally enable it based on sel.
    // Enabling is performed only in response to a synchronized request
    // coming from the other clock domain (req_clk2_pulse_dst) to avoid
    // cross-domain races and ensure the source clock is disabled first.
    // If a request pulse from clk1 domain arrives, enable clk2 here
    if (req_clk2_pulse_dst) begin
      clk2_en <= 1'b1;
    end
  end
  // In clk1 domain, react to pulses from clk2 domain to enable clk1
  always_ff @(posedge clk1) begin
    if (req_clk1_pulse_dst) begin
      clk1_en <= 1'b1;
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

