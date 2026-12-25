`timescale 1ns/1ps

module cfar_CutScan_tb;
  logic test_pass = 0;
  logic        clk_i    = 0;
  logic        rst_n_i  = 0;
  logic        clear_i  = 0;
  logic        enable_i = 0;
  logic [79:0] d_mask_i = '1;

  logic [8:0]  r_o;
  logic [6:0]  d_o;
  logic [14:0] rd_idx_o;
  logic        cut_valid_o;
  logic        completed_o;

  cfar_CutScan dut (
    .clk_i(clk_i),
    .rst_n_i(rst_n_i),
    .clear_i(clear_i),
    .enable_i(enable_i),
    .d_mask_i(d_mask_i),
    .r_o(r_o),
    .d_o(d_o),
    .rd_idx_o(rd_idx_o),
    .cut_valid_o(cut_valid_o),
    .completed_o(completed_o)
  );

  // Generate clock
  always #5 clk_i = ~clk_i; // T=10ns, f=100MHz

  // CA-CFAR 32/2: margin = (32+2)/2 = 17, valid rows 17..270 (nRange = 288).
  localparam int FIRST_VALID = 17;
  localparam int LAST_VALID  = 270;

  function automatic logic expected_valid(input int i, input logic [79:0] mask);
    int r, d;
    begin
      r = i % 288;
      d = i / 288;
      expected_valid = mask[d] && (r >= FIRST_VALID) && (r <= LAST_VALID);
    end
  endfunction

  // Counter and CUT valid at cell i (sampled after the clock edge).
  task automatic check_cell(input int i, input logic [79:0] mask, input string what);
    begin
      if (rd_idx_o !== i[14:0] || r_o !== (i % 288) ||
          d_o !== (i / 288) || completed_o !== 1'b0)
        $fatal(1, "%s: counter at cell %0d", what, i);
      if (cut_valid_o !== expected_valid(i, mask))
        $fatal(1, "%s: cut_valid at cell %0d (r=%0d d=%0d)", what, i, i % 288, i / 288);
    end
  endtask

  // Count one complete map with enable_i = 1 (cell 0 is already on the outputs).
  task automatic scan_map(input logic [79:0] mask, input string what);
    int valid_count, valid_expected;
    begin
      valid_count = 0;
      valid_expected = 0;
      for (int d = 0; d < 80; d++)
        if (mask[d]) valid_expected += LAST_VALID - FIRST_VALID + 1;

      check_cell(0, mask, what);
      @(negedge clk_i);
      enable_i = 1;
      for (int i = 1; i < 23040; i++) begin
        @(posedge clk_i);
        #1;
        check_cell(i, mask, what);
        if (cut_valid_o) valid_count = valid_count + 1;
      end

      // Complete the last cell
      @(posedge clk_i);
      #1;
      if (completed_o !== 1'b1 || r_o !== 9'd287 ||
          d_o !== 7'd79 || rd_idx_o !== 15'd23039 || cut_valid_o !== 1'b0)
        $fatal(1, "%s: DONE FAIL", what);

      // Stop: nothing moves after done
      @(posedge clk_i);
      #1;
      if (completed_o !== 1'b1 || r_o !== 9'd287 ||
          d_o !== 7'd79 || rd_idx_o !== 15'd23039)
        $fatal(1, "%s: STOP FAIL", what);

      // Valid CUT count of the complete map (the valid cell 0 is never in the loop: r=0)
      if (valid_count !== valid_expected)
        $fatal(1, "%s: %0d valid CUTs, expected %0d", what, valid_count, valid_expected);
      $display("PASS %s: %0d valid CUTs", what, valid_count);
      @(negedge clk_i);
      enable_i = 0;
    end
  endtask

  // Start a new map without global reset.
  task automatic clear_map(input logic [79:0] mask);
    begin
      @(negedge clk_i);
      d_mask_i = mask;
      clear_i = 1;
      @(posedge clk_i);
      #1;
      if (r_o !== '0 || d_o !== '0 || rd_idx_o !== '0 || completed_o !== 1'b0)
        $fatal(1, "CLEAR FAIL");
      @(negedge clk_i);
      clear_i = 0;
      enable_i = 0;
    end
  endtask

  logic [79:0] mask_pattern;

  initial begin
    mask_pattern = '1;
    mask_pattern[5]  = 1'b0;
    mask_pattern[7]  = 1'b0;
    mask_pattern[40] = 1'b0;
    d_mask_i = mask_pattern;

    // Test 1: Reset
    @(posedge clk_i);
    #1;
    if (r_o !== '0 || d_o !== '0 || rd_idx_o !== '0 || completed_o !== '0)
      $fatal(1, "RESET FAIL");
    if (cut_valid_o !== 1'b0)
      $fatal(1, "RESET cut_valid");
    $display("RESET PASS");

    // Test 2: Hold
    @(negedge clk_i);
    rst_n_i  = 1;
    enable_i = 0;
    repeat (3) begin
      @(posedge clk_i);
      #1;
      if (r_o !== '0 || d_o !== '0 || rd_idx_o !== '0 || completed_o !== '0)
        $fatal(1, "HOLD FAIL");
    end
    $display("HOLD PASS");

    // Test 3: Complete map, two disabled Doppler bins in the middle and one at 40
    scan_map(mask_pattern, "masked map");

    // Test 4: Clear after done, all Doppler bins enabled (valid rows 17..270 of every column)
    clear_map('1);
    scan_map('1, "all Doppler bins");

    // Test 5: Clear in the middle of a map
    clear_map('1);
    @(negedge clk_i);
    enable_i = 1;
    repeat (1000) @(posedge clk_i);
    #1;
    if (rd_idx_o !== 15'd1000 || r_o !== 9'd136 || d_o !== 7'd3)
      $fatal(1, "MID-MAP COUNT FAIL");
    clear_map(mask_pattern);          // clear has priority over enable_i
    $display("CLEAR PASS");

    // Test 6: Disabled Doppler: no CUT is valid in any cell
    clear_map('0);
    scan_map('0, "no Doppler bin");

    $display("ALL TEST PASSES");
    test_pass = 1'b1;
    $finish;
  end
endmodule
