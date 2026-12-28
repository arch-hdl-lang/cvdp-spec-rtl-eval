// bcd_counter.sv - 24-hour BCD clock
module bcd_counter (
  input  logic clk,
  input  logic rst,

  output logic [3:0] ms_hr,
  output logic [3:0] ls_hr,
  output logic [3:0] ms_min,
  output logic [3:0] ls_min,
  output logic [3:0] ms_sec,
  output logic [3:0] ls_sec
);

// Registered state (outputs are registered directly)
logic [3:0] ms_hr_d, ls_hr_d, ms_min_d, ls_min_d, ms_sec_d, ls_sec_d;
logic [3:0] max_ls_hr;

// Combinational next-state logic
always_comb begin
  // local helpers (max_ls_hr computed below)
  // local helpers
  max_ls_hr = (ms_hr == 4'd2) ? 4'd3 : 4'd9;
  // default: hold current values
  ms_hr_d  = ms_hr;
  ls_hr_d  = ls_hr;
  ms_min_d = ms_min;
  ls_min_d = ls_min;
  ms_sec_d = ms_sec;
  ls_sec_d = ls_sec;

  // increment one second on every clock tick (handled in sequential block)
  // implement cascade increment semantics
  if (1) begin
    if (ls_sec != 4'd9) begin
      ls_sec_d = ls_sec + 1;
    end else begin
      ls_sec_d = 4'd0;
      if (ms_sec != 4'd5) begin
        ms_sec_d = ms_sec + 1;
      end else begin
        ms_sec_d = 4'd0;
        // increment minute units
        if (ls_min != 4'd9) begin
          ls_min_d = ls_min + 1;
        end else begin
          ls_min_d = 4'd0;
          if (ms_min != 4'd5) begin
            ms_min_d = ms_min + 1;
          end else begin
            ms_min_d = 4'd0;
            // increment hours with 24-hour wrap (00..23)
            max_ls_hr = (ms_hr == 4'd2) ? 4'd3 : 4'd9;

            if (ls_hr != max_ls_hr) begin
              ls_hr_d = ls_hr + 1;
            end else begin
              ls_hr_d = 4'd0;
              if (ms_hr != 4'd2) begin
                ms_hr_d = ms_hr + 1;
              end else begin
                // reached 23 -> wrap to 00
                ms_hr_d = 4'd0;
              end
            end
          end
        end
      end
    end
  end
end

// Sequential register update with asynchronous active-high reset
always_ff @(posedge clk or posedge rst) begin
  if (rst) begin
    ms_hr  <= 4'd0;
    ls_hr  <= 4'd0;
    ms_min <= 4'd0;
    ls_min <= 4'd0;
    ms_sec <= 4'd0;
    ls_sec <= 4'd0;
  end else begin
    ms_hr  <= ms_hr_d;
    ls_hr  <= ls_hr_d;
    ms_min <= ms_min_d;
    ls_min <= ls_min_d;
    ms_sec <= ms_sec_d;
    ls_sec <= ls_sec_d;
  end
end

endmodule
