/*
 CFAR CUT scan (C Fixed)

 Range-Doppler counter:
 if (r == nRange - 1)
 {
   r = 0;
   d++;
 }
 else
   r++;

 rd_idx = r + nRange*d;
 Advance only after a CUT result is emitted.

 CUT valid:
 cut_valid = d_mask[d] && (r >= margin) && (r < nRange - margin);
*/

module cfar_CutScan (
  input  logic        clk_i,
  input  logic        rst_n_i,

  input  logic        clear_i,  // Start a new map without global reset.
  input  logic        enable_i,
  input  logic [79:0] d_mask_i,

  output logic [8:0]  r_o,
  output logic [6:0]  d_o,
  output logic [14:0] rd_idx_o,
  output logic        cut_valid_o,
  output logic        completed_o
);

  localparam int nRange = 288;
  localparam int k_cfar = 32;
  localparam int e_cfar = 2;
  localparam int margin = (k_cfar + e_cfar) / 2;

  always_ff @(posedge clk_i) begin
    if (!rst_n_i || clear_i) begin
      r_o      <= '0;
      d_o      <= '0;
      rd_idx_o <= '0;
      completed_o   <= 1'b0;
    end
    else if (enable_i && !completed_o) begin
      if (r_o == 9'd287 && d_o == 7'd79)
        completed_o <= 1'b1;
      else begin
        rd_idx_o <= rd_idx_o + 1'b1;
        if (r_o == 9'd287) begin
          r_o <= '0;
          d_o <= d_o + 1'b1;
        end
        else
          r_o <= r_o + 1'b1;
      end
    end
  end

  assign cut_valid_o = d_mask_i[d_o] &&
    (r_o >= margin) && (r_o < nRange - margin);
endmodule
