/*
 Training sum (C Fixed)

 sum_train = 0;
 sum_train -= outgoing ACE values;
 sum_train += incoming ACE values;

 Maximum sum = 32 * 16 = 512 (10 bit).
*/

module cfar_Sum (
  input  logic        clk_i,
  input  logic        rst_n_i,

  input  logic        clear_i,
  input  logic        add_i,
  input  logic        sub_i,
  input  logic [4:0]  ace_value_i,

  output logic [9:0]  sum_train_o
);

  always_ff @(posedge clk_i) begin
    if (!rst_n_i || clear_i)
      sum_train_o <= '0;
    else if (sub_i)
      sum_train_o <= sum_train_o - {5'b0, ace_value_i};
    else if (add_i)
      sum_train_o <= sum_train_o + {5'b0, ace_value_i};
  end
endmodule
