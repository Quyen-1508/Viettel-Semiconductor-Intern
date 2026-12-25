/*
 CA-CFAR detection (C Fixed)

 detect_map[rd_idx] =
   (ACE_code * k_cfar << 5) > alpha * sum_train;

 k_cfar = 32: ACE_code << 10 (15 bit, maximum 16 << 10 = 16384).
 alpha * sum_train: maximum 127 * 512 = 65024 (16 bit).
 Both sides use 16 bit, strict >.
*/

module cfar_Detect (
  input  logic [4:0] ace_value_i,
  input  logic [6:0] alpha_i,
  input  logic [9:0] sum_train_i,
  input  logic       cut_valid_i,

  output logic       detect_o
);

  assign detect_o = cut_valid_i &&
    ({1'b0, ace_value_i, 10'b0} >
    ({9'b0, alpha_i} * {6'b0, sum_train_i}));
endmodule
