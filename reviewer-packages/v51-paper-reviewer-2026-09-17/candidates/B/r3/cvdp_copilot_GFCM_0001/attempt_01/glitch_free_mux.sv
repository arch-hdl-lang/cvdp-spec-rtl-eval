// glitch_free_mux.sv
// Glitch-free clock mux switching between clk1 and clk2 per spec.
module glitch_free_mux(
  input  logic clk1,
  input  logic clk2,
  input  logic sel,
  input  logic rst_n,
  output logic clkout
);

  // Enables for each clock; updated only in respective clock domain
  logic clk1_en; // updated in clk1 domain
  logic clk2_en; // updated in clk2 domain

  // Synchronize sel into both clock domains
  logic sel_sync1, sel_sync1_d;
  logic sel_sync2, sel_sync2_d;

  // Synchronize other domain enables into each domain
  logic clk1_en_sync_clk2, clk1_en_sync_clk2_d;
  logic clk2_en_sync_clk1, clk2_en_sync_clk1_d;

  // Request toggles for cross-domain handshake
  logic req_clk2_toggle; // toggled in clk1 domain to request clk2 enable
  logic req_clk2_sync_clk2, req_clk2_sync_clk2_d;
  logic req_clk2_seen_clk2;

  logic req_clk1_toggle; // toggled in clk2 domain to request clk1 enable
  logic req_clk1_sync_clk1, req_clk1_sync_clk1_d;
  logic req_clk1_seen_clk1;

  //------------------
  // clk1 domain logic
  //------------------
  always_ff @(posedge clk1 or negedge rst_n) begin
    if (!rst_n) begin
      sel_sync1 <= 1'b0;
      sel_sync1_d <= 1'b0;
      clk2_en_sync_clk1 <= 1'b0;
      clk2_en_sync_clk1_d <= 1'b0;
      req_clk1_sync_clk1 <= 1'b0;
      req_clk1_sync_clk1_d <= 1'b0;

      clk1_en <= 1'b0;
      req_clk2_toggle <= 1'b0;
      req_clk1_seen_clk1 <= 1'b0;
    end else begin
      // synchronize sel into clk1 domain
      sel_sync1 <= sel_sync1_d;
      sel_sync1_d <= sel;

      // synchronize clk2_en into clk1 domain
      clk2_en_sync_clk1 <= clk2_en_sync_clk1_d;
      clk2_en_sync_clk1_d <= clk2_en; // sampled from clk2 domain

      // synchronize req from clk2 into clk1 domain
      req_clk1_sync_clk1 <= req_clk1_sync_clk1_d;
      req_clk1_sync_clk1_d <= req_clk1_toggle; // from clk2 domain toggled

      // detect new req from clk2
      if (req_clk1_sync_clk1 != req_clk1_seen_clk1) begin
        // new request to enable clk1
        req_clk1_seen_clk1 <= req_clk1_sync_clk1;
        // enable clk1 only when clk2 appears disabled
        if (!clk2_en_sync_clk1) begin
          clk1_en <= 1'b1;
        end
        // otherwise wait until clk2_en_sync_clk1 becomes 0 on a later edge
      end else begin
        // normal switch-off detection: if sel indicates we should disable clk1
        if (clk1_en) begin
          if (sel_sync1) begin
            // sel changed to select clk2: disable clk1 and request clk2 enable
            clk1_en <= 1'b0;
            req_clk2_toggle <= ~req_clk2_toggle;
          end
        end else begin
          // if currently disabled and local sel says select clk1 and clk2 is disabled, enable
          if (!clk2_en_sync_clk1 && !sel_sync1) begin
            clk1_en <= 1'b1;
          end
        end
      end
    end
  end

  //------------------
  // clk2 domain logic
  //------------------
  always_ff @(posedge clk2 or negedge rst_n) begin
    if (!rst_n) begin
      sel_sync2 <= 1'b0;
      sel_sync2_d <= 1'b0;
      clk1_en_sync_clk2 <= 1'b0;
      clk1_en_sync_clk2_d <= 1'b0;
      req_clk2_sync_clk2 <= 1'b0;
      req_clk2_sync_clk2_d <= 1'b0;

      clk2_en <= 1'b0;
      req_clk1_toggle <= 1'b0;
      req_clk2_seen_clk2 <= 1'b0;
    end else begin
      // synchronize sel into clk2 domain
      sel_sync2 <= sel_sync2_d;
      sel_sync2_d <= sel;

      // synchronize clk1_en into clk2 domain
      clk1_en_sync_clk2 <= clk1_en_sync_clk2_d;
      clk1_en_sync_clk2_d <= clk1_en; // sampled from clk1 domain

      // synchronize req from clk1 into clk2 domain
      req_clk2_sync_clk2 <= req_clk2_sync_clk2_d;
      req_clk2_sync_clk2_d <= req_clk2_toggle; // from clk1 domain toggled

      // detect new req from clk1
      if (req_clk2_sync_clk2 != req_clk2_seen_clk2) begin
        req_clk2_seen_clk2 <= req_clk2_sync_clk2;
        // enable clk2 only when clk1 appears disabled
        if (!clk1_en_sync_clk2) begin
          clk2_en <= 1'b1;
        end
        // otherwise wait until clk1_en_sync_clk2 becomes 0 on later edges
      end else begin
        // normal switch-off detection: if sel indicates disable clk2
        if (clk2_en) begin
          if (!sel_sync2) begin
            // sel changed to select clk1: disable clk2 and request clk1 enable
            clk2_en <= 1'b0;
            req_clk1_toggle <= ~req_clk1_toggle;
          end
        end else begin
          // if currently disabled and local sel says select clk2 and clk1 is disabled, enable
          if (!clk1_en_sync_clk2 && sel_sync2) begin
            clk2_en <= 1'b1;
          end
        end
      end
    end
  end

  // clkout combinationally driven by gated clocks; ensure low during reset
  always_comb begin
    if (!rst_n) begin
      clkout = 1'b0;
    end else begin
      clkout = (clk1 & clk1_en) | (clk2 & clk2_en);
    end
  end

endmodule
