/*
 CFAR control (C Fixed)

 if (cut_valid)
 {
   if (r == margin)
     // initialize training window
   else
     // move training window
 }

 RTL FSM: read 32 training cells for the first CUT.
 For subsequent CUTs: remove two cells, add two cells.
 Read the CUT after the sum is ready.
*/

module cfar_Control (
  input  logic        clk_i,
  input  logic        rst_n_i,

  input  logic        start_i,
  input  logic [8:0]  r_i,
  input  logic [14:0] rd_idx_i,
  input  logic        cut_valid_i,
  input  logic        rd_valid_i,

  output logic        busy_o,
  output logic        rd_en_o,
  output logic [14:0] rd_addr_o,
  output logic        sum_clear_o,
  output logic        sum_add_o,
  output logic        sum_sub_o,
  output logic        output_valid_o
);

  typedef enum logic [2:0] {
    IDLE, CHECK_CUT, READ_REQUEST, READ_WAIT, OUTPUT_CELL
  } state_t;

  state_t state;
  logic [5:0] sample_idx;

  assign busy_o         = (state != IDLE);
  assign output_valid_o = (state == OUTPUT_CELL);
  assign rd_en_o        = (state == READ_REQUEST);
  assign sum_clear_o    = (state == CHECK_CUT) && cut_valid_i && (r_i == 9'd17);

  // WAIT consumes the memory response only once.
  assign sum_add_o = (state == READ_WAIT) && rd_valid_i &&
    ((r_i == 9'd17 && sample_idx < 6'd32) ||
    (r_i != 9'd17 && sample_idx >= 6'd2 && sample_idx < 6'd4));
  assign sum_sub_o = (state == READ_WAIT) && rd_valid_i &&
    (r_i != 9'd17 && sample_idx < 6'd2);

  // Address offsets exactly match the C Fixed sliding window.
  always_comb begin
    rd_addr_o = rd_idx_i;
    if (state == READ_REQUEST) begin
      if (r_i == 9'd17) begin
        if (sample_idx < 6'd16)
          rd_addr_o = rd_idx_i - 15'd17 + {9'b0, sample_idx};
        else if (sample_idx < 6'd32)
          rd_addr_o = rd_idx_i + 15'd2 + {9'b0, sample_idx} - 15'd16;
      end
      else begin
        case (sample_idx)
          6'd0: rd_addr_o = rd_idx_i - 15'd18; // old left
          6'd1: rd_addr_o = rd_idx_i + 15'd1;  // old right
          6'd2: rd_addr_o = rd_idx_i - 15'd2;  // new left
          6'd3: rd_addr_o = rd_idx_i + 15'd17; // new right
          default: rd_addr_o = rd_idx_i;       // CUT
        endcase
      end
    end
  end

  always_ff @(posedge clk_i) begin
    if (!rst_n_i) begin
      state      <= IDLE;
      sample_idx <= '0;
    end
    else begin
      case (state)
        IDLE: begin
          if (start_i)
            state <= CHECK_CUT;
        end

        CHECK_CUT: begin
          sample_idx <= '0;
          if (cut_valid_i)
            state <= READ_REQUEST;
          else
            state <= OUTPUT_CELL;
        end

        READ_REQUEST: state <= READ_WAIT;

        READ_WAIT: begin
          if (rd_valid_i) begin
            if ((r_i == 9'd17 && sample_idx == 6'd32) ||
              (r_i != 9'd17 && sample_idx == 6'd4))
              state <= OUTPUT_CELL;
            else begin
              sample_idx <= sample_idx + 1'b1;
              state <= READ_REQUEST;
            end
          end
        end

        OUTPUT_CELL: begin
          if (rd_idx_i == 15'd23039)
            state <= IDLE;
          else
            state <= CHECK_CUT;
        end

        default: state <= IDLE;
      endcase
    end
  end
endmodule
