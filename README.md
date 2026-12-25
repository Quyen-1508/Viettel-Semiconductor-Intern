# Hệ thống tích hợp cảm nhận và truyền thông (ISAC) dựa trên chuẩn 3GPP


## 1. Giới thiệu

Đề tài nghiên cứu hệ thống Integrated Sensing and Communication (ISAC) với máy phát và máy thu đồng vị trí (monostatic), sử dụng dạng sóng 5G NR và mô hình kênh dựa trên các đặc tả 3GPP.

Hệ thống thực hiện phát hiện mục tiêu, ước lượng khoảng cách, vận tốc xuyên tâm và hướng mục tiêu trong điều kiện có tự nhiễu, phản xạ từ môi trường và nhiễu nền.

Đề tài tập trung vào mô phỏng hệ thống, phát triển thuật toán, đánh giá độ chính xác tính toán và thiết kế phần cứng số.

## 2. Kiến trúc hệ thống

```mermaid
flowchart TD
    A["Tạo tín hiệu 5G NR"] --> B["Mô hình kênh và tín hiệu thu"]
    B --> C["Tiền xử lý tín hiệu"]
    C --> D["Xử lý Range–Doppler"]
    D --> E["Xử lý không gian và phát hiện mục tiêu"]
    E --> F["Kết quả phát hiện"]
```

## 3. Quy trình phát triển

```mermaid
flowchart LR
    A["MATLAB"] --> B["C Floating-Point"]
    B --> C["C Fixed-Point"]
    C --> D["RTL Design"]
    D --> E["RTL Verification"]
```

| Giai đoạn        | Nội dung                                                                                      |
| ---------------- | --------------------------------------------------------------------------------------------- |
| MATLAB           | Mô phỏng hệ thống, phát triển thuật toán và đánh giá hiệu năng phát hiện mục tiêu.            |
| C Floating-Point | Triển khai thuật toán bằng C và đối chiếu kết quả với mô hình tham chiếu MATLAB.              |
| C Fixed-Point    | Lượng tử hóa dữ liệu, đánh giá sai số và lựa chọn độ rộng bit phục vụ triển khai phần cứng.   |
| RTL Design       | Thiết kế kiến trúc và các module phần cứng bằng SystemVerilog.                                |
| RTL Verification | Xây dựng testbench, sử dụng dữ liệu kiểm thử tham chiếu và phân tích dạng sóng trên ModelSim. |

## 4. Mô phỏng và đánh giá hiệu năng

- Đánh giá khả năng phát hiện mục tiêu trên bản đồ khoảng cách – Doppler (Range–Doppler).
- So sánh kết quả trước và sau khi khử nhiễu từ môi trường.
- Đánh giá xác suất phát hiện và xác suất báo động giả.
- So sánh kết quả giữa các mô hình Floating-Point và Fixed-Point.



## 5. Thiết kế và kiểm chứng RTL

Phần triển khai phần cứng hiện tại tập trung vào bộ phát hiện mục tiêu sử dụng ngưỡng thích nghi CA-CFAR (Cell-Averaging Constant False Alarm Rate).

Các công việc chính:

- Phân chia chức năng thành các module bộ nhớ, tạo địa chỉ, điều khiển và xử lý phát hiện.
- Xác định giao diện, độ rộng bit và tín hiệu điều khiển của từng module.
- Thiết kế logic tổ hợp và logic tuần tự bằng SystemVerilog.
- Xây dựng testbench, mô phỏng RTL và phân tích dạng sóng trên ModelSim.
- Sử dụng kết quả từ mô hình phần mềm làm tham chiếu cho quá trình kiểm chứng phần cứng.

Quá trình phát triển và kiểm chứng RTL đang được tiếp tục theo từng module.

## 6. Ngôn ngữ và công cụ

| Nội dung                   | Ngôn ngữ và công cụ |
| -------------------------- | ------------------- |
| Mô phỏng hệ thống          | MATLAB, 5G Toolbox  |
| Triển khai thuật toán      | C                   |
| Thiết kế phần cứng số      | SystemVerilog       |
| Mô phỏng và kiểm chứng RTL | ModelSim            |
| Quản lý phiên bản          | Git                 |

## 7. Mã nguồn

Repository này giới thiệu tổng quan đề tài, quy trình phát triển và kết quả thực hiện.

Phần RTL CA-CFAR (mã nguồn SystemVerilog, testbench và test vector) nằm trong thư mục [4. ISAC_RTL](4.%20ISAC_RTL/). Mã nguồn MATLAB và C được lưu trữ riêng trong thời gian thực hiện đồ án.
