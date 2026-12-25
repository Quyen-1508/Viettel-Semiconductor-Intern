/*
 Read ACE value (C Fixed)
 aceMap2D[rd_idx];

 RAM: 288 x 80, UQ1.4 (5 bit, code 0..16).
 Synchronous read, read-first.
*/

module ace_Memory (
  input  logic        clk_i,
  input  logic        rst_n_i, // active low (0)

  input  logic        wr_en_i,
  input  logic [14:0] wr_addr_i, // nRange=288 x nDoppler=80
  input  logic [4:0]  wr_data_i, // UQ1.4 (x.xxxx)

  input  logic        rd_en_i,
  input  logic [14:0] rd_addr_i, // addr mu?n ??c

  output logic [4:0]  rd_data_o,
  output logic        rd_valid_o
);

  logic [4:0] aceMap2D [0:23039]; // 1 cell 5 bit, 23040 cell

  always_ff @(posedge clk_i) begin
    if (!rst_n_i) begin
      rd_data_o  <= '0;
      rd_valid_o <= 1'b0;
    end
    else begin
      if (wr_en_i && wr_addr_i < 15'd23040)
        aceMap2D[wr_addr_i] <= wr_data_i;

      rd_valid_o <= rd_en_i && rd_addr_i < 15'd23040;
      if (rd_en_i) begin
        if (rd_addr_i < 15'd23040)
          rd_data_o <= aceMap2D[rd_addr_i];
        else
          rd_data_o <= '0;
      end
    end
  end
endmodule
