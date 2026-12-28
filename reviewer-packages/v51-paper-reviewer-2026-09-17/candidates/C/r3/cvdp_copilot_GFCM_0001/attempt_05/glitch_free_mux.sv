// Glitch-free clock multiplexer
// Switches between clk1 and clk2 on sel without producing glitches.
module glitch_free_mux (
  input logic clk1,
  input logic clk2,
  input logic sel,
  input logic rst_n,
  output logic clkout
);

  // select: 0->clk1, 1->clk2 (synchronous to one of the clocks)
  // active-low asynchronous reset
  // Internal state: one source enabled at a time; handshake flags for safe switch.
  logic clk1_en;
  logic clk2_en;
  // Cross-domain request toggles: source domain toggles a bit, destination domain
  // detects the edge through a two-stage synchronizer and performs the enable.
  logic req_to_2_tgl;
  // toggled by clk1 domain when requesting clk2
  logic req_to_1_tgl;
  // toggled by clk2 domain when requesting clk1
  // Synchronizers and detectors in destination domains (clk2-side and clk1-side).
  logic req2_s1;
  // clk2 domain stage1
  logic req2_s2;
  // clk2 domain stage2 (stable sample)
  logic req2_prev;
  // previous value to detect edge
  // synchronized view of remote enables to avoid relying on unsynchronized reads
  logic clk1_en_sync_s1;
  // clk2 domain view stage1
  logic clk1_en_sync_s2;
  // clk2 domain view stage2
  // direct single-sample of sel in clk1 domain to detect an edge on the same cycle
  logic sel1_prev_raw;
  // direct single-sample of sel in clk2 domain to detect an edge on the same cycle
  logic sel2_prev_raw;
  logic req1_s1;
  // clk1 domain stage1
  logic req1_s2;
  // clk1 domain stage2
  logic req1_prev;
  // previous value to detect edge
  logic clk2_en_sync_s1;
  // clk1 domain view stage1
  logic clk2_en_sync_s2;
  // clk1 domain view stage2
  // Choose output clock combinationally from the enabled source; drive low during reset.
  always_comb begin
    if (!rst_n) begin
      clkout = 0;
    end else if (clk1_en) begin
      clkout = clk1;
    end else if (clk2_en) begin
      clkout = clk2;
    end else begin
      // both disabled: drive low to avoid glitches
      clkout = 0;
    end
  end
  // clk1 domain: sample sel and perform disable/enable actions on clk1 rising edge.
  always_ff @(posedge clk1 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en <= 0;
      clk2_en_sync_s1 <= 0;
      clk2_en_sync_s2 <= 0;
      req1_prev <= 0;
      req1_s1 <= 0;
      req1_s2 <= 0;
      req_to_2_tgl <= 0;
      sel1_prev_raw <= 0;
    end else begin
      // If both enables are clear (post-reset), enable the selected source on its first edge.
      if (!clk1_en && !clk2_en && sel == 0) begin
        clk1_en <= 1;
      end
      // If currently using clk1 and sel requests clk2, disable clk1 on this clk1 edge and toggle request to clk2.
      // Use the direct sample so that when sel is synchronous to clk1 we act on the same edge.
      if (clk1_en && sel1_prev_raw == 0 && sel == 1) begin
        clk1_en <= 0;
        req_to_2_tgl <= !req_to_2_tgl;
      end
      // Synchronize requests from clk2 domain requesting a switch to clk1.
      req1_s1 <= req_to_1_tgl;
      // stage1 sample of async toggle
      req1_s2 <= req1_s1;
      // stage2
      // also synchronize the remote enable (clk2_en) so we only enable after seeing it low
      clk2_en_sync_s1 <= clk2_en;
      clk2_en_sync_s2 <= clk2_en_sync_s1;
      if (req1_s2 != req1_prev && req1_s2 == 1 && clk2_en_sync_s2 == 0) begin
        // edge detected: enable clk1 now
        clk1_en <= 1;
        req1_prev <= req1_s2;
      end else begin
        // update previous sample when no action
        req1_prev <= req1_s2;
      end
      // update direct previous sample for sel
      sel1_prev_raw <= sel;
    end
  end
  // clk2 domain: symmetric actions on clk2 rising edge.
  always_ff @(posedge clk2 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en_sync_s1 <= 0;
      clk1_en_sync_s2 <= 0;
      clk2_en <= 0;
      req2_prev <= 0;
      req2_s1 <= 0;
      req2_s2 <= 0;
      req_to_1_tgl <= 0;
      sel2_prev_raw <= 0;
    end else begin
      if (!clk1_en && !clk2_en && sel == 1) begin
        clk2_en <= 1;
      end
      // If currently using clk2 and sel requests clk1, disable clk2 and toggle request to clk1.
      // Use the direct sample so that when sel is synchronous to clk2 we act on the same edge.
      if (clk2_en && sel2_prev_raw == 1 && sel == 0) begin
        clk2_en <= 0;
        req_to_1_tgl <= !req_to_1_tgl;
      end
      // Synchronize requests from clk1 domain requesting a switch to clk2.
      req2_s1 <= req_to_2_tgl;
      // stage1 sample of async toggle
      req2_s2 <= req2_s1;
      // stage2
      // also synchronize the remote enable (clk1_en) so we only enable after seeing it low
      clk1_en_sync_s1 <= clk1_en;
      clk1_en_sync_s2 <= clk1_en_sync_s1;
      if (req2_s2 != req2_prev && req2_s2 == 1 && clk1_en_sync_s2 == 0) begin
        // edge detected: enable clk2 now
        clk2_en <= 1;
        req2_prev <= req2_s2;
      end else begin
        req2_prev <= req2_s2;
      end
      // update direct previous sample for sel
      sel2_prev_raw <= sel;
    end
  end

endmodule

