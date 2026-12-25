`timescale 1ns/1ps
module cfar_Detect_tb;
  logic test_pass = 0;
  logic [4:0] ace_value_i;
  logic [6:0] alpha_i;
  logic [9:0] sum_train_i;
  logic cut_valid_i, detect_o;

  cfar_Detect dut (
    .ace_value_i(ace_value_i),
    .alpha_i(alpha_i),
    .sum_train_i(sum_train_i),
    .cut_valid_i(cut_valid_i),
    .detect_o(detect_o)
  );

  initial begin
    // Test 1: Equal to threshold (10 << 10 = 80 * 128)
    cut_valid_i = 1;
    alpha_i = 7'd80;
    sum_train_i = 10'd128;
    ace_value_i = 5'd10;
    #1;
    if (detect_o !== 0)
      $fatal(1, "equality");

    // Test 2: One LSB above threshold
    ace_value_i = 5'd11;
    #1;
    if (detect_o !== 1)
      $fatal(1, "one LSB above");

    // Test 3: One LSB below threshold
    ace_value_i = 5'd9;
    #1;
    if (detect_o !== 0)
      $fatal(1, "one LSB below");

    // Test 4: Zero training sum
    sum_train_i = 0;
    ace_value_i = 1;
    #1;
    if (detect_o !== 1)
      $fatal(1, "zero train");

    // Test 5: Invalid CUT
    cut_valid_i = 0;
    #1;
    if (detect_o !== 0)
      $fatal(1, "invalid CUT");
    cut_valid_i = 1;

    // Test 6: Maximum product (127 * 512 = 65024, 16 bit)
    sum_train_i = 10'd512;
    alpha_i = 7'd127;
    ace_value_i = 5'd16;
    #1;
    if (detect_o !== 0)
      $fatal(1, "max multiply");

    // Test 7: Maximum ACE, small alpha
    alpha_i = 7'd1;
    #1;
    if (detect_o !== 1)
      $fatal(1, "max CUT");

    // Test 8: Every ACE code, alpha and training sum of the C Fixed contract
    for (int a = 0; a <= 16; a++) begin
      for (int k = 0; k <= 127; k++) begin
        for (int s = 0; s <= 512; s++) begin
          ace_value_i = a[4:0];
          alpha_i = k[6:0];
          sum_train_i = s[9:0];
          #1;
          if (detect_o !== ((a * 1024) > (k * s)))
            $fatal(1, "exhaustive: ace %0d alpha %0d sum %0d", a, k, s);
        end
      end
    end
    $display("PASS cfar_Detect");
    test_pass = 1'b1;
    $finish;
  end
endmodule
