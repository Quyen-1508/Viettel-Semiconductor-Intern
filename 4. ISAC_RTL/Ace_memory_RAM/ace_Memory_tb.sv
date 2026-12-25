`timescale 1ns/1ps
module ace_Memory_tb;
  logic test_pass = 0;
  logic clk_i = 0, rst_n_i = 0;
  logic wr_en_i = 0, rd_en_i = 0;
  logic [14:0] wr_addr_i = 0, rd_addr_i = 0;
  logic [4:0] wr_data_i = 0;
  logic [4:0] rd_data_o;
  logic rd_valid_o;

  ace_Memory dut (
    .clk_i(clk_i),
    .rst_n_i(rst_n_i),
    .wr_en_i(wr_en_i),
    .wr_addr_i(wr_addr_i),
    .wr_data_i(wr_data_i),
    .rd_en_i(rd_en_i),
    .rd_addr_i(rd_addr_i),
    .rd_data_o(rd_data_o),
    .rd_valid_o(rd_valid_o)
  );

  // Generate clock
  always #5 clk_i = ~clk_i; // T=10ns, f=100MHz

  initial begin
    // Test 1: Reset
    @(posedge clk_i);
    #1;
    if (rd_valid_o !== 1'b0 || rd_data_o !== 5'd0)
      $fatal(1, "reset");
    @(negedge clk_i);

    // Test 2: Write first and last RAM addresses
    rst_n_i = 1;
    wr_en_i = 1;
    wr_addr_i = 0;
    wr_data_i = 5'd9;
    @(negedge clk_i);
    wr_addr_i = 23039;
    wr_data_i = 5'd16;
    @(negedge clk_i);

    // Test 3: Read first and last RAM addresses
    wr_en_i = 0;
    rd_en_i = 1;
    rd_addr_i = 0;
    @(posedge clk_i);
    #1;
    if (!rd_valid_o || rd_data_o !== 5'd9)
      $fatal(1, "first address");
    @(negedge clk_i);
    rd_addr_i = 23039;
    @(posedge clk_i);
    #1;
    if (!rd_valid_o || rd_data_o !== 5'd16)
      $fatal(1, "last address");

    // Test 4: Same-address read/write (read-first)
    @(negedge clk_i);
    wr_en_i = 1;
    wr_addr_i = 23039;
    wr_data_i = 5'd7;
    @(posedge clk_i);
    #1;
    if (!rd_valid_o || rd_data_o !== 5'd16)
      $fatal(1, "read first");
    @(negedge clk_i);
    wr_en_i = 0;
    @(posedge clk_i);
    #1;
    if (!rd_valid_o || rd_data_o !== 5'd7)
      $fatal(1, "updated value");

    @(negedge clk_i);

    // Test 5: Invalid address
    rd_addr_i = 23040;
    wr_addr_i = 23040;
    wr_en_i = 1;
    @(posedge clk_i);
    #1;
    if (rd_valid_o !== 1'b0 || rd_data_o !== 5'd0)
      $fatal(1, "invalid address");
    @(negedge clk_i);
    wr_en_i = 0;

    // Test 6: Read disabled
    rd_en_i = 0;
    @(posedge clk_i);
    #1;
    if (rd_valid_o !== 1'b0)
      $fatal(1, "read disabled");

    // Test 7: Every 5 bit pattern is stored and read back
    @(negedge clk_i);
    wr_en_i = 1;
    for (int i = 0; i < 32; i++) begin
      wr_addr_i = 15'd100 + i[14:0];
      wr_data_i = i[4:0];
      @(negedge clk_i);
    end
    wr_en_i = 0;
    rd_en_i = 1;
    for (int i = 0; i < 32; i++) begin
      rd_addr_i = 15'd100 + i[14:0];
      @(posedge clk_i);
      #1;
      if (!rd_valid_o || rd_data_o !== i[4:0])
        $fatal(1, "5 bit pattern %0d", i);
      @(negedge clk_i);
    end
    $display("PASS ace_Memory");
    test_pass = 1'b1;
    $finish;
  end
endmodule
