/*

 ca_cfar(aceMap2D, nRange, nDoppler, d_mask,
     k_cfar, e_cfar, alpha, detect_map);

 Load ACE RAM, start CFAR, output one result per RD cell.
 Sample detect_o at posedge clk_i when detect_valid_o = 1.
 ACE UQ1.4 (5 bit), alpha UQ2.5 (7 bit).
*/

module cfar_Top (
  input  logic        clk_i,
  input  logic        rst_n_i,

  input  logic        wr_en_i,
  input  logic [14:0] wr_addr_i,
  input  logic [4:0]  wr_data_i,
  input  logic        start_i,
  input  logic [6:0]  alpha_i,
  input  logic [79:0] d_mask_i,

  output logic        processing_o,
  output logic        completed_o,
  output logic        detect_valid_o,
  output logic [14:0] rd_idx_o,
  output logic        detect_o
);

  logic [8:0]  r;
  logic        cut_valid;
  logic        rd_en, rd_valid;
  logic [14:0] rd_addr;
  logic [4:0]  ace_value;
  logic        sum_clear, sum_add, sum_sub;
  logic [9:0]  sum_train;
  logic [6:0]  alpha;
  logic [79:0] d_mask;

  // Keep frame-level configuration stable for the complete processing run.
  always_ff @(posedge clk_i) begin
    if (!rst_n_i) begin
      alpha  <= '0;
      d_mask <= '0;
    end
    else if (start_i && !processing_o) begin
      alpha  <= alpha_i;
      d_mask <= d_mask_i;
    end
  end

  ace_Memory u_memory (
    .clk_i(clk_i),
    .rst_n_i(rst_n_i),
    .wr_en_i(wr_en_i && !processing_o && !start_i),
    .wr_addr_i(wr_addr_i),
    .wr_data_i(wr_data_i),
    .rd_en_i(rd_en),
    .rd_addr_i(rd_addr),
    .rd_data_o(ace_value),
    .rd_valid_o(rd_valid)
  );

  cfar_CutScan u_scan (
    .clk_i(clk_i),
    .rst_n_i(rst_n_i),
    .clear_i(start_i && !processing_o),
    .enable_i(detect_valid_o),
    .d_mask_i(d_mask),
    .r_o(r),
    .d_o(),
    .rd_idx_o(rd_idx_o),
    .cut_valid_o(cut_valid),
    .completed_o(completed_o)
  );

  cfar_Control u_control (
    .clk_i(clk_i),
    .rst_n_i(rst_n_i),
    .start_i(start_i && !processing_o),
    .r_i(r),
    .rd_idx_i(rd_idx_o),
    .cut_valid_i(cut_valid),
    .rd_valid_i(rd_valid),
    .processing_o(processing_o),
    .rd_en_o(rd_en),
    .rd_addr_o(rd_addr),
    .sum_clear_o(sum_clear),
    .sum_add_o(sum_add),
    .sum_sub_o(sum_sub),
    .output_valid_o(detect_valid_o)
  );

  cfar_Sum u_sum (
    .clk_i(clk_i),
    .rst_n_i(rst_n_i),
    .clear_i(sum_clear || (start_i && !processing_o)),
    .add_i(sum_add),
    .sub_i(sum_sub),
    .ace_value_i(ace_value),
    .sum_train_o(sum_train)
  );

  cfar_Detect u_detect (
    .ace_value_i(ace_value),
    .alpha_i(alpha),
    .sum_train_i(sum_train),
    .cut_valid_i(cut_valid && detect_valid_o),
    .detect_o(detect_o)
  );
endmodule
