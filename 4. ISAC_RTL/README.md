# ISAC RTL — CA-CFAR B1

Đồng bộ C Fixed B1 integer: 288 range × 80 Doppler, k_cfar=32,
e_cfar=2, margin=17. Range hợp lệ 17..270 (0-based).
ACE UQ1.4 (5 bit, code 0..16), alpha UQ2.5 (7 bit, code 1..127).
Một RAM đọc đồng bộ, một bộ tích lũy; không chia, không mean/threshold làm tròn.

## Module

| Module | Chức năng |
|---|---|
| ace_Memory | RAM 23040 × 5, read-first, read_valid sau cạnh clock, chặn địa chỉ ngoài map |
| cfar_CutScan | r (9 bit), d (7 bit), rd_idx (15 bit), cut_valid (mask và range hợp lệ), done; giữ địa chỉ khi không enable |
| cfar_Control | FSM: IDLE → CHECK_CUT → READ_REQUEST → READ_WAIT → OUTPUT_CELL |
| cfar_Sum | một sum_train 10 bit (tối đa 512); trừ mẫu cũ trước khi cộng mẫu mới |
| cfar_Detect | ACE << 10 (15 bit) > alpha * sum_train (16 bit); strict > |
| cfar_Top | kết nối 5 module; nạp dữ liệu, start, busy, done, output |

cfar_CutScan gộp rd_Counter và cfar_Valid, có clear_i để bắt đầu frame mới.
Không có r_valid hay d_valid riêng, không thêm FSM.
cfar_Control giữ nguyên, chỉ đổi tên rd_Idx thành rd_idx.
Các testbench cũ đã cập nhật port và bit width.
Không dùng lại file ModelSim work, .mpf, .bak, waveform, sơ đồ cũ vì
chúng không còn phản ánh đầy đủ kiến trúc hiện tại.

## Giao diện top và timing

- Reset đồng bộ active-low (rst_n_i=0 tại cạnh lên).
- Khi busy_o=0 và start_i=0, nạp ACE đủ 23040 địa chỉ bằng wr_en_i.
- alpha_i và d_mask_i là hệ số/mask của cả map, chốt ở cạnh nhận start_i.
- start_i là xung một clock, không ghi RAM cùng clock start.
- Khi busy_o=1, mọi ghi RAM và start đều bị bỏ qua.
- detect_valid_o=1: đọc rd_idx_o và detect_o tại cạnh lên clock.
  Mỗi địa chỉ xuất đúng một kết quả theo range trước Doppler, kể cả CUT invalid
  (detect=0). Không có ready/backpressure; đầu nhận phải luôn sẵn sàng.
- done_o giữ mức 1 sau khi nhận kết quả cuối, tự xóa khi start frame tiếp theo.
  RAM không reset nội dung; cần nạp đầy đủ trước mỗi frame dữ liệu mới.
- Giả định input vector đã kiểm tra hợp lệ ở host.

CUT đầu mỗi Doppler active: 32 mẫu training + 1 mẫu CUT.
CUT tiếp theo: 2 lần trừ, 2 lần cộng, 1 lần đọc CUT.
RAM một cổng đọc, mỗi lần đọc gồm REQUEST và WAIT.
Invalid CUT không đọc RAM. Chưa tối ưu throughput/resource hay synthesis.
Cấu hình RTL cố định 32/2; không dùng nguyên thiết kế này cho 24/2 mà chưa sửa
margin, địa chỉ, số mẫu, shift/multiply và kiểm thử.

## Test vector và chạy

`test_vectors/masked` và `test_vectors/edges` gồm input_fixed.txt,
output_fixed.txt từ chính C Fixed mới nhất (UQ1.4/UQ2.5) cùng HEX cho RTL.
Map trung gian HEX do oracle nguyên tính độc lập (verify_vectors.py --hex).
Masked: dữ liệu Golden thật, alpha 125, Doppler bin 7 tắt (cột bị mask để 0).
Edge fixture (alpha 80 = 2.5) chứa bằng ngưỡng, ±1 LSB, guard, training zero,
ACE max, mask, và dữ liệu thay đổi; cả hai fixture đều đủ 23040 cell.

ModelSim (mở thư mục ISAC_RTL, Transcript):
```
do run_all.do
```
hoặc shell:
```
vsim -c -do run_all.do
bash run_iverilog.sh
```
Chọn lệnh phù hợp với simulator. Top testbench tự kiểm tra detect, địa chỉ,
cut_valid và sum_train trên hai frame liên tiếp, không reset giữa hai frame.
Các unit TB cho memory, cfar_CutScan, sum và detect.

Python (không cần simulator):
```
python tests/check_schedule.py
```

## Kết quả đã thực sự kiểm chứng

- Golden từ C Fixed (GCC strict warnings) khớp oracle integer.
- Python mô phỏng trình tự REQUEST/WAIT và cửa sổ:
  masked: 23040 cell, 102542 RAM read, 251164 clock dự kiến, 69 hit;
  edges: 23040 cell, 88264 RAM read, 222608 clock dự kiến, 752 hit.
- Cả 46080 detect và các sum hợp lệ khớp Golden.
- C Fixed khớp oracle integer trước khi ghi HEX (verify_vectors.py).
- ModelSim ASE 2020.1, do run_all.do: 6 testbench PASS, 0 error, 0 warning.
  Top masked 251164 clock, edges 222608 clock, bằng số Python dự kiến.
- Chưa chạy Icarus/Verilator (run_iverilog.sh chỉ kiểm tra cú pháp).
  Chưa có kết quả synthesis/timing.


## Phiên bản đồng nhất cách trình bày

Cách trình bày giữ như bản B1_updated: comment phân rõ tương ứng C Fixed,
indent 2 spaces ở các module, khai báo kết nối DUT tường minh và đánh số test.
Logic đã đổi theo UQ1.4/UQ2.5 (bit width, shift) và gộp cfar_CutScan,
nên phép đối chiếu token với B1_updated không còn áp dụng.
Golden Vector đã tạo lại theo C Fixed mới.
