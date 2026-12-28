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

// Simple toggle-based pulse synchronizer: src toggles a bit when data_in changes,
// destination domain detects the toggle (after multi-stage synchronization)
// and produces a one-cycle pulse in the dst_clk domain. This avoids exposing
// the raw source data asynchronously to the destination domain which could
// enable the destination too early and cause overlapping clocks / glitches.
module Req12 #(
  parameter int STAGES = 3
) (
  input logic src_clk,
  input logic dst_clk,
  input logic rst,
  input logic data_in,
  output logic data_out
);

  // Pulse synchronizer: src_clk → dst_clk
  // Source: pulse → toggle; Destination: sync toggle → edge detect → pulse
  logic toggle_src;
  logic sync_chain [0:STAGES-1];
  logic pulse_dst;
  
  always_ff @(posedge src_clk) begin
    if (!rst) toggle_src <= 1'b0;
    else if (data_in) toggle_src <= ~toggle_src;
  end
  
  always_ff @(posedge dst_clk) begin
    if (!rst) begin
      for (int i = 0; i < STAGES; i++) sync_chain[i] <= 1'b0;
    end else begin
      sync_chain[0] <= toggle_src;
      for (int i = 1; i < STAGES; i++) sync_chain[i] <= sync_chain[i-1];
    end
  end
  
  assign data_out = sync_chain[STAGES-1] ^ sync_chain[STAGES-2];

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

  // Pulse synchronizer: src_clk → dst_clk
  // Source: pulse → toggle; Destination: sync toggle → edge detect → pulse
  logic toggle_src;
  logic sync_chain [0:STAGES-1];
  logic pulse_dst;
  
  always_ff @(posedge src_clk) begin
    if (!rst) toggle_src <= 1'b0;
    else if (data_in) toggle_src <= ~toggle_src;
  end
  
  always_ff @(posedge dst_clk) begin
    if (!rst) begin
      for (int i = 0; i < STAGES; i++) sync_chain[i] <= 1'b0;
    end else begin
      sync_chain[0] <= toggle_src;
      for (int i = 1; i < STAGES; i++) sync_chain[i] <= sync_chain[i-1];
    end
  end
  
  assign data_out = sync_chain[STAGES-1] ^ sync_chain[STAGES-2];

endmodule

