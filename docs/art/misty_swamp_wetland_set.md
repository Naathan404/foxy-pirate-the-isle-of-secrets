# Bộ ground đầm lầy Misty: 10 mẫu

> **Đã xóa (14/12/2026).** Không phòng nào còn dùng bộ này; ảnh và `.tres` đã gỡ khỏi repo.
> Các liên kết PNG bên dưới chỉ còn trong lịch sử git. Tài liệu giữ lại để tham khảo.

Mẫu 01 là bản room00 v7 đã duyệt; mẫu 02–10 là chín bố cục mới tạo bằng imagegen built-in.
Tất cả là PNG vuông 1254 × 1254, albedo đất/nước cùng phong cách và màu.
Mục tiêu khoảng 40% nước / 60% đất; tỉ lệ từng ảnh sinh mới chưa được đo chính xác.
Các vùng nước có kích thước khác nhau, có nước vào phần bên trong phòng; tránh mạng lạch quá vụn.

Room00 dùng mẫu 05 theo ảnh người dùng chọn để dành phần đất giữa cho lửa trại.
Bộ 10 mẫu đã được phân ngẫu nhiên cố định vào 42 phòng Large/Medium còn lại;
không random lại khi chạy game. Phòng ngang 29 và phòng dọc 38 dùng hai ground riêng theo tỉ lệ phòng.
Dùng material riêng cho Large/Medium, giữ shader, footprint và UV scale theo loại phòng.
Bảng gán thực tế: [Ground theo phòng](misty_swamp_ground_assignments.md).

[Prompt đầy đủ](prompts/misty_swamp_wetland_set.txt)

| Mẫu | Bố cục | File |
| --- | --- | --- |
| 01 | Room00 đã duyệt | [PNG](../../assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_01.png) |
| 02 | Hai vũng lớn chéo nhau | [PNG](../../assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_02.png) |
| 03 | Hồ dài lệch tâm | Đã gỡ, không phòng nào dùng |
| 04 | Ba vũng phân tầng | [PNG](../../assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_04.png) |
| 05 | Vũng cong và bãi đất rộng | [PNG](../../assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_05.png) |
| 06 | Cụm hồ lệch trái | [PNG](../../assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_06.png) |
| 07 | Hai vũng nối lạch ngắn | [PNG](../../assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_07.png) |
| 08 | Vũng ngang và hồ nhỏ sâu trong đất | [PNG](../../assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_08.png) |
| 09 | Hồ phân nhánh rộng | Đã gỡ, không phòng nào dùng |
| 10 | Cụm vũng rải không đều | [PNG](../../assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_10.png) |

## Ground riêng cho ngang và dọc

Ngoài bộ 10 mẫu trên, có thêm hai texture theo tỉ lệ phòng:

- Room29 ngang: `misty_swamp_wetland_horizontal_01.png` (đã gỡ, phòng có ground riêng).
- Room38 dọc: `misty_swamp_wetland_vertical_01.png` (đã gỡ, phòng có ground riêng).

Hai material hiện có của room29/38 trỏ tới các texture mới trong thư mục
`assets/sprites/biomes/misty_swamp/ground/wetland_set/`. Giữ shader, footprint,
collision, transform nền và đường nối. Mục tiêu khoảng 40% nước / 60% đất,
chưa đo phân vùng chính xác trên từng ảnh.
[Prompt hai texture](prompts/misty_swamp_wetland_corridors.txt).
