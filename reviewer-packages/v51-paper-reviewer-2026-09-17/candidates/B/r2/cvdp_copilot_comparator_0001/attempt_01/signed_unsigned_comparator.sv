// signed_unsigned_comparator.sv
// Parameterized comparator: signed mode and magnitude mode
module signed_unsigned_comparator
  #(parameter WIDTH = 5)
  (
    input  logic [WIDTH-1:0] i_A,
    input  logic [WIDTH-1:0] i_B,
    input  logic             i_enable,
    input  logic             i_mode, // 1: signed mode, 0: magnitude mode
    output logic             o_greater,
    output logic             o_less,
    output logic             o_equal
  );

  // Signed views
  logic signed [WIDTH-1:0] sA;
  logic signed [WIDTH-1:0] sB;

  // Magnitude views (mask off MSB)
  logic [WIDTH-1:0] magA;
  logic [WIDTH-1:0] magB;
  logic [WIDTH-1:0] mag_mask;

  // Internal one-hot result
  logic greater;
  logic less;
  logic equal;

  always_comb begin
    // signed casts
    sA = $signed(i_A);
    sB = $signed(i_B);

    // create mask with MSB = 0 and lower bits = 1 (handles WIDTH==1)
    mag_mask = {1'b0, {(WIDTH-1){1'b1}}};
    magA = i_A & mag_mask;
    magB = i_B & mag_mask;

    // default outputs
    greater = 1'b0;
    less    = 1'b0;
    equal   = 1'b0;

    if (i_enable) begin
      if (i_mode) begin // signed comparison
        if (sA > sB) begin
          greater = 1'b1;
        end else if (sA < sB) begin
          less = 1'b1;
        end else begin
          equal = 1'b1;
        end
      end else begin // magnitude comparison (ignore sign bit)
        if (magA > magB) begin
          greater = 1'b1;
        end else if (magA < magB) begin
          less = 1'b1;
        end else begin
          equal = 1'b1;
        end
      end
    end
  end

  assign o_greater = greater;
  assign o_less    = less;
  assign o_equal   = equal;

endmodule
