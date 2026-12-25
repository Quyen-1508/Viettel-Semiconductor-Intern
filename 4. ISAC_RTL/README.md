# ISAC RTL — CA-CFAR B1

Thiết kế SystemVerilog của bộ phát hiện CA-CFAR trên bản đồ ACE Range–Doppler, đối chiếu với mô hình C Fixed-Point.

| Thông số | Giá trị |
|---|---|
| Kích thước bản đồ | 288 range × 80 Doppler (23040 cell) |
| Cửa sổ | k_cfar = 32 training, e_cfar = 2 guard (tổng cả hai phía), margin = 17 |
| Range hợp lệ | r = 17..270 (đếm từ 0) |
| ACE | UQ1.4, 5 bit, code 0..16 |
| alpha | UQ2.5, 7 bit, code 1..127 |
| Tổng training | 10 bit, tối đa 512 |
| So sánh | `(ACE << 10) > alpha * sum_train`, 16 bit, dấu `>` chặt |

Không dùng phép chia, không làm tròn giá trị trung bình hay ngưỡng. Một RAM đọc đồng bộ và một bộ tích lũy.

![Cửa sổ trượt CA-CFAR](cfar_sliding_window.png)

## Kiến trúc

![Sơ đồ khối cfar_Top](Cfar_top_Interconnect/cfar_Top_block_diagram.png)

| Module | Chức năng | Sơ đồ |
|---|---|---|
| [ace_Memory](Ace_memory_RAM/ace_Memory.sv) | RAM 23040 × 5 bit, read-first, `rd_valid_o` sau một cạnh clock, chặn địa chỉ ngoài bản đồ | [flowchart](Ace_memory_RAM/ace_Memory_flowchart.png) |
| [cfar_CutScan](Cfar_cutscan_Counter_Comparator/cfar_CutScan.sv) | Đếm r, d, rd_idx; tạo `cut_valid` (mask Doppler và range hợp lệ) và `done` | [flowchart](Cfar_cutscan_Counter_Comparator/cfar_CutScan_flowchart.png) |
| [cfar_Control](Cfar_control_FSM/cfar_Control.sv) | FSM điều khiển và tạo địa chỉ đọc | [FSM](Cfar_control_FSM/cfar_Control_FSM.png), [clock](Cfar_control_FSM/cfar_Control_flowchart.png), [địa chỉ](Cfar_control_FSM/cfar_Control_address_flowchart.png) |
| [cfar_Sum](Cfar_sum_Adder_Subtractor_Register/cfar_Sum.sv) | Cộng, trừ tổng training | [flowchart](Cfar_sum_Adder_Subtractor_Register/cfar_Sum_flowchart.png) |
| [cfar_Detect](Cfar_detect_Multiplier_Comparator/cfar_Detect.sv) | Nhân và so sánh với ngưỡng (logic tổ hợp) | [flowchart](Cfar_detect_Multiplier_Comparator/cfar_Detect_flowchart.png) |
| [cfar_Top](Cfar_top_Interconnect/cfar_Top.sv) | Kết nối năm module, chốt alpha và mask | [flowchart](Cfar_top_Interconnect/cfar_Top_flowchart.png) |

## FSM và số clock

![FSM của cfar_Control](Cfar_control_FSM/cfar_Control_FSM.png)

| Loại CUT | Số lần đọc RAM | Số clock |
|---|---|---|
| CUT hợp lệ đầu tiên của mỗi cột Doppler | 32 training + 1 CUT | 68 |
| CUT hợp lệ tiếp theo | 2 trừ + 2 cộng + 1 CUT | 12 |
| CUT không hợp lệ | 0 | 2 |

Mỗi lần đọc gồm hai trạng thái READ và WAIT.

## Giao diện top

- Reset đồng bộ, tích cực mức thấp (`rst_n_i = 0` tại cạnh lên).
- Khi `processing_o = 0` và `start_i = 0`, host nạp đủ 23040 giá trị ACE bằng `wr_en_i`.
- `alpha_i` và `d_mask_i` dùng cho cả bản đồ, được chốt tại cạnh nhận `start_i`.
- `start_i` là xung một clock; không ghi RAM trong cùng clock đó.
- Khi `processing_o = 1`, lệnh ghi RAM và `start_i` bị bỏ qua.
- Khi `detect_valid_o = 1`, đầu nhận đọc `rd_idx_o` và `detect_o` tại cạnh lên. Mỗi cell xuất đúng một kết quả, range chạy trước Doppler, kể cả cell không hợp lệ (`detect_o = 0`). Không có ready/backpressure.
- `completed_o` giữ mức 1 sau kết quả cuối, tự xóa khi start frame tiếp theo.
- Reset không xóa nội dung RAM; cần nạp đủ dữ liệu trước mỗi frame mới.
- Giả định dữ liệu đầu vào đã được host kiểm tra hợp lệ.

## Test vector

`test_vectors/masked` và `test_vectors/edges` gồm `input_fixed.txt`, `output_fixed.txt` từ mô hình C Fixed và các file HEX cho RTL. Các bản đồ trung gian (`sum_train_map`, `cut_valid_map`) được tính độc lập bằng số nguyên. Mã nguồn C Fixed và script tạo vector không nằm trong repository này.

| Bộ | alpha | Doppler bị tắt | Nội dung |
|---|---|---|---|
| masked | 125 (≈ 3.906) | bin 7 | Dữ liệu Golden từ mô phỏng |
| edges | 80 (= 2.5) | 12 bin | Bằng ngưỡng, ±1 LSB, guard, training bằng 0, ACE lớn nhất, mask |

## Cách chạy

ModelSim, chạy trong thư mục `4. ISAC_RTL`:

```
vsim -c -do run_all.do
```

hoặc trong Transcript của ModelSim: `do run_all.do`. Chạy xong, gõ `quit -f` để thoát chế độ dòng lệnh.

Kiểm tra lịch đọc RAM bằng Python (không cần simulator):

```
python tests/check_schedule.py
```

Có thêm `run_iverilog.sh` cho Icarus Verilog (script này chưa được chạy kiểm chứng).

## Kết quả kiểm chứng

ModelSim Intel FPGA Starter Edition 2020.1: 5 testbench PASS, 0 error, 0 warning.

| Testbench | Nội dung kiểm tra |
|---|---|
| ace_Memory_tb | Reset, ghi/đọc, read-first, địa chỉ ngoài bản đồ, mọi giá trị 5 bit |
| cfar_CutScan_tb | Reset, giữ trạng thái, quét toàn bản đồ, clear, mask Doppler |
| cfar_Sum_tb | Reset, tổng lớn nhất, trừ, cộng, clear |
| cfar_Detect_tb | Các trường hợp biên và quét toàn bộ tổ hợp ACE, alpha, sum_train |
| cfar_Top_tb | Hai frame liên tiếp không reset; so từng cell detect, địa chỉ, cut_valid, sum_train |

| Bộ vector | Clock | Lần đọc RAM | Số cell phát hiện |
|---|---|---|---|
| masked | 251164 | 102542 | 69 |
| edges | 222608 | 88264 | 752 |

Số clock trên ModelSim trùng với mô hình Python.

## Giới hạn

- Cấu hình cố định k_cfar = 32, e_cfar = 2. Muốn đổi phải sửa margin, địa chỉ, số mẫu, phép dịch/nhân và kiểm thử lại.
- Chưa tối ưu thông lượng và tài nguyên.
- Chưa có kết quả synthesis và timing.
