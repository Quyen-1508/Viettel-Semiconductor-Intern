`timescale 1ns/1ps
module cfar_Top_tb;
  logic test_pass = 0;
  logic clk_i = 0, rst_n_i = 0, wr_en_i = 0, start_i = 0;
  logic [14:0] wr_addr_i = 0;
  logic [4:0] wr_data_i = 0;
  logic [6:0] alpha_i = 0;
  logic [79:0] d_mask_i = 0;
  logic processing_o, completed_o, detect_valid_o, detect_o;
  logic [14:0] rd_idx_o;

  logic [4:0] ace_values [0:23039];
  logic [6:0] alpha_value [0:0];
  logic mask_values [0:79];
  logic expected_detect [0:23039];
  logic [9:0] expected_sum [0:23039];
  logic expected_valid [0:23039];


  cfar_Top dut (
    .clk_i(clk_i),
    .rst_n_i(rst_n_i),
    .wr_en_i(wr_en_i),
    .wr_addr_i(wr_addr_i),
    .wr_data_i(wr_data_i),
    .start_i(start_i),
    .alpha_i(alpha_i),
    .d_mask_i(d_mask_i),
    .processing_o(processing_o),
    .completed_o(completed_o),
    .detect_valid_o(detect_valid_o),
    .rd_idx_o(rd_idx_o),
    .detect_o(detect_o)
  );

  // Generate clock
  always #5 clk_i = ~clk_i; // T=10ns, f=100MHz

  task automatic run_frame(input string folder);
    integer index, cycles;
    begin
      $readmemh({folder, "/aceMap2D.hex"}, ace_values);
      $readmemh({folder, "/alpha.hex"}, alpha_value);
      $readmemh({folder, "/d_mask.hex"}, mask_values);
      $readmemh({folder, "/detect_map.hex"}, expected_detect);
      $readmemh({folder, "/sum_train_map.hex"}, expected_sum);
      $readmemh({folder, "/cut_valid_map.hex"}, expected_valid);

      @(negedge clk_i);
      alpha_i = alpha_value[0];
      for (int d = 0; d < 80; d++) d_mask_i[d] = mask_values[d];

      // Preload every address. Drive on falling edges.
      for (int i = 0; i < 23040; i++) begin
        wr_en_i = 1;
        wr_addr_i = i[14:0];
        wr_data_i = ace_values[i];
        @(negedge clk_i);
      end
      wr_en_i = 0;
      start_i = 1;
      @(negedge clk_i);
      start_i = 0;

      // Sample output on rising edge before registered state advances.
      index = 0;
      cycles = 0;
      while (index < 23040 && cycles < 500000) begin
        @(posedge clk_i);
        cycles = cycles + 1;
        if (detect_valid_o) begin
          if (rd_idx_o !== index[14:0] ||
              detect_o !== expected_detect[index])
            $fatal(1, "detect/index mismatch: %s cell %0d", folder, index);
          if (dut.cut_valid !== expected_valid[index])
            $fatal(1, "valid mismatch: %s cell %0d", folder, index);
          if (expected_valid[index] && dut.sum_train !== expected_sum[index])
            $fatal(1, "sum mismatch: %s cell %0d", folder, index);
          index = index + 1;
        end
      end
      if (index != 23040)
        $fatal(1, "timeout: %s", folder);
      @(negedge clk_i);
      if (completed_o !== 1'b1 || processing_o !== 1'b0 || detect_valid_o !== 1'b0)
        $fatal(1, "done protocol");
      $display("PASS %s: %0d cells, %0d processing clocks", folder, index, cycles);
    end
  endtask

  initial begin
    repeat (2) @(negedge clk_i);
    rst_n_i = 1;
    run_frame("test_vectors/masked");
    // Second start without global reset.
    run_frame("test_vectors/edges");
    $display("PASS full CA-CFAR and restart");
    test_pass = 1'b1;
    $finish;
  end
endmodule
