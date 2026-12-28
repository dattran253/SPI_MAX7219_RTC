# SPI điều khiển LED Matrix MAX7219

**[Đọc báo cáo (PDF)](./Bao_cao_SPI_MAX7219.pdf) · [▶ Xem video demo trực tiếp](https://dattran253.github.io/SPI_MAX7219_RTC/Demo_SPI_MAX7219_RTC.mp4) · [Tải video MP4](https://raw.githubusercontent.com/dattran253/SPI_MAX7219_RTC/main/Demo_SPI_MAX7219_RTC.mp4)**

Video dài 1 phút 21 giây và đã được tắt tiếng.

Đề tài xây dựng đồng hồ thời gian thực trên kit FPGA Arty A7-35T. Màn hình LED ma trận 8×8 hiển thị lần lượt từng phần của chuỗi `HH:MM:SS` bằng cách cuộn ngang từng cột. Người dùng có thể chỉnh giờ trực tiếp bằng các nút trên kit.

## Nguyên lý hoạt động

Mỗi giây, FPGA đọc giờ, phút và giây từ DS3231 qua giao tiếp I²C. Mạch giữ nguyên giá trị thời gian trong suốt một lượt cuộn để các chữ số không thay đổi giữa chừng. Mạch tra mẫu ký tự trong ROM, ghép các cột điểm ảnh rồi gửi dữ liệu từng hàng qua SPI đến MAX7219 để điều khiển ma trận LED.

## Thao tác trên kit

| Điều khiển | Chức năng |
| --- | --- |
| `SW0 = 0` | Hiển thị chữ F để kiểm tra ma trận LED |
| `SW0 = 1` | Hiển thị giờ, phút và giây dưới dạng chữ chạy |
| `BTN0` | Khởi động lại mạch điều khiển trên FPGA |
| `BTN1` | Tăng một giờ |
| `BTN2` | Tăng một phút |
| `BTN3` | Đặt số giây về 00 |

## Mở dự án trong Vivado

Tải toàn bộ kho bằng **Code → Download ZIP**, giải nén rồi mở [SPI_MAX7219_RTC.xpr](./SPI_MAX7219_RTC.xpr) trong Vivado. Giữ thư mục `SPI_MAX7219_RTC.srcs` cùng cấp với tệp dự án.

- [Mã nguồn](./SPI_MAX7219_RTC.srcs/sources_1/new/) gồm các mô-đun giao tiếp, đọc thời gian và điều khiển hiển thị. Tệp [top.vhd](./SPI_MAX7219_RTC.srcs/sources_1/new/top.vhd) kết nối các mô-đun.
- [Testbench](./SPI_MAX7219_RTC.srcs/sim_1/new/) dùng để mô phỏng từng mô-đun và toàn hệ thống. Chọn `tb_top` làm mô-đun mô phỏng cấp cao nhất rồi chạy **Run Behavioral Simulation** để kiểm tra toàn hệ thống.
- [arty_a7.xdc](./SPI_MAX7219_RTC.srcs/constrs_1/new/arty_a7.xdc) khai báo các chân kết nối trên kit.

## Thông tin đề tài

- **Học phần** Thực tập cơ sở 2 · Học viện Kỹ thuật Mật mã · 2026
- **Sinh viên thực hiện** Trần Quốc Đạt · Lớp DT7A
- **Giảng viên hướng dẫn** ThS. Nguyễn Thanh Ngọc
