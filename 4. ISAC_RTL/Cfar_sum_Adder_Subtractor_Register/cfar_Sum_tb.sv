`timescale 1ns/1ps
module cfar_Sum_tb;
  logic test_pass = 0;
  logic clk_i = 0, rst_n_i = 0, clear_i = 0, add_i = 0, sub_i = 0;
  logic [4:0] ace_value_i = 0;
  logic [9:0] sum_train_o;

  cfar_Sum dut (
    .clk_i(clk_i),
    .rst_n_i(rst_n_i),
    .clear_i(clear_i),
    .add_i(add_i),
    .sub_i(sub_i),
    .ace_value_i(ace_value_i),
    .sum_train_o(sum_train_o)
  );

  // Generate clock
  always #5 clk_i = ~clk_i; // T=10ns, f=100MHz

  initial begin
    // Test 1: Reset
    @(posedge clk_i);
    #1;
    if (sum_train_o !== 10'd0)
      $fatal(1, "reset");
    @(negedge clk_i);

    // Test 2: Maximum sum (32 training cells)
    rst_n_i = 1;
    add_i = 1;
    ace_value_i = 5'd16;
    repeat (32) @(posedge clk_i);
    #1;
    if (sum_train_o !== 10'd512)
      $fatal(1, "maximum sum");
    @(negedge clk_i);

    // Test 3: Remove two old training cells
    add_i = 0;
    sub_i = 1;
    repeat (2) @(posedge clk_i);
    #1;
    if (sum_train_o !== 10'd480)
      $fatal(1, "remove two");
    @(negedge clk_i);

    // Test 4: Add two new training cells
    sub_i = 0;
    add_i = 1;
    ace_value_i = 5'd1;
    repeat (2) @(posedge clk_i);
    #1;
    if (sum_train_o !== 10'd482)
      $fatal(1, "add two");
    @(negedge clk_i);
    add_i = 0;

    // Test 5: Clear accumulator
    clear_i = 1;
    @(posedge clk_i);
    #1;
    if (sum_train_o !== 10'd0)
      $fatal(1, "clear");
    $display("PASS cfar_Sum");
    test_pass = 1'b1;
    $finish;
  end
endmodule
