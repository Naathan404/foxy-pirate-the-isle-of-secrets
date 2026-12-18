# Misty Swamp: prop cần sinh ảnh (gửi Codex)

Soạn 19/12/2026 cho 10 khu trong [`misty_district_gimmicks.md`](../world/misty_district_gimmicks.md).
Ảnh đang dùng trong game cho các món dưới đây là **ảnh tạm**. Ghi chú về code ở cuối.

## Quy cách chung (mọi ảnh)

- Phong cách giống bộ `assets/sprites/biomes/misty_swamp/props/city/` (40 món đã duyệt):
  - vẽ tay;
  - viền mực mềm;
  - tông rêu, ô-liu, bùn;
  - nhìn nghiêng 3/4 từ trên xuống (camera 45°);
  - ánh sáng từ trên trái.
- Một vật mỗi ảnh, đứng thẳng, chân chạm đáy ảnh.
- Nền trong suốt (PNG RGBA). Không đổ bóng xuống đất, vì game tự vẽ bóng.
- Không chữ, không logo, không mặt người.
- Xuất ảnh gốc 1024 px. Khi đưa vào game, thu về `chiều cao (m) / 0.0107 px` theo `make_district_props.py`.
- Mỗi món chính kèm biến thể `_b` (dáng hoặc góc khác) nếu cột "Biến thể" ghi có.
- Màu riêng theo khu:
  - Hồ máu: đỏ sẫm, gỉ sắt.
  - Rừng nấm: xanh lục lam phát sáng, **không tím** (trùng màu quái Nấm).
  - Xóm phai màu: vẽ màu thường; game tự làm xám.

## Thay ảnh tạm (đã có trong game, cần bản đẹp)

| Tên file | Món | Cao (m) | Biến thể | Ghi chú |
| --- | --- | --- | --- | --- |
| `misty_city_grave_cross` | Mộ gỗ thủy thủ: cọc gỗ, dây thừng, vòng neo nhỏ | 2,5 | có | Nghĩa địa thủy thủ |
| `misty_city_boat_wreck` | Xác xuồng gỗ úp nửa, mục | 2,0 | có | Ảnh ngang, dài ~3 m |
| `misty_city_scarecrow` | Bù nhìn áo rách, nón lá | 2,7 | có | Ruộng bỏ hoang |
| `misty_city_haystack` | Đụn rơm ướt, xẹp | 2,0 | có | |
| `misty_city_sluice_gate` | Cổng cống gỗ kẹt nửa chừng, có tay quay | 2,8 | không | Dấu mốc lối bí mật |
| `misty_city_topiary` | Bụi cây cắt tỉa mọc lởm chởm trong chậu đá | 2,4 | có | Công viên |
| `misty_city_fountain` | Đài phun nước cạn, rêu phủ | 2,6 | không | Rộng ~2,6 m |
| `misty_city_bench` | Ghế đá công viên nứt | 1,5 | có | |

## Món mới theo khu

| Khu | Tên file đề xuất | Món | Cao (m) | Biến thể | Chặn đường? |
| --- | --- | --- | --- | --- | --- |
| Nghĩa địa | `misty_city_grave_stone` | Bia đá khắc hình neo | 1,6 | có | có |
| Nghĩa địa | `misty_city_mast_grave` | Cột buồm gãy cắm đất, buồm rách | 3,5 | không | có |
| Ruộng | `misty_city_paddy_bank` | Bờ ruộng đất đắp ngắn | 0,6 | có | không (đi xuyên) |
| Ruộng | `misty_city_water_wheel` | Guồng nước gỗ vỡ | 3,0 | không | có |
| Công viên | `misty_city_park_gate` | Cổng sắt công viên hoen gỉ | 3,2 | không | có (hai trụ) |
| Công viên | `misty_city_bird_statue` | Tượng chim đá trên bệ | 2,2 | không | có |
| Làng nhà sàn | `misty_city_plank_bridge` | Cầu ván nối hai nhà sàn | 0,8 | có | không |
| Làng nhà sàn | `misty_city_dugout` | Thuyền độc mộc buộc vào cọc | 1,0 | có | có |
| Làng nhà sàn | `misty_city_net_rack` | Giàn phơi lưới cá | 2,4 | có | có |
| Phố lễ hội | `misty_city_lantern_string` | Dây đèn lồng giăng giữa hai cột | 3,2 | có | có (chân cột) |
| Phố lễ hội | `misty_city_stall` | Sạp hàng mái vải | 2,6 | có | có |
| Phố lễ hội | `misty_city_festival_drum` | Trống lễ trên giá | 1,8 | không | có |
| Phố lễ hội | `misty_city_festival_arch` | Cổng chào tre treo cờ | 4,0 | không | có (hai chân) |
| Xóm phai màu | `misty_city_well_roof` | Giếng có mái ngói | 2,6 | không | có |
| Rừng khổng lồ | `misty_giant_trunk` | Thân cây khổng lồ (cắt khung, không thấy tán) | 7,0 | có | có |
| Rừng khổng lồ | `misty_root_arch` | Vòm rễ đi xuyên dưới được | 3,5 | không | có (hai chân) |
| Rừng khổng lồ | `misty_fallen_log` | Cây đổ nằm ngang | 1,4 | có | có |
| Hồ máu | `misty_city_spear_cluster` | Cụm giáo cũ cắm đất | 2,2 | có | có |
| Hồ máu | `misty_city_broken_shield` | Khiên gỗ vỡ dựng nghiêng | 1,2 | có | có |
| Hồ máu | `misty_city_torn_banner` | Cờ rách trên cán gãy (không biểu tượng phe) | 3,0 | có | có |
| Hồ máu | `misty_red_rock` | Đá đỏ gỉ sắt | 1,4 | có | có |
| Rừng nấm | `misty_giant_mushroom` | Nấm khổng lồ phát sáng (ba dáng: cao, thấp, cụm) | 3–5 | 3 dáng | có |
| Rừng nấm | `misty_bounce_mushroom` | Nấm bật mũ tròn căng (gimmick, thay Hoa Gió) | 1,3 | không | có |
| Thánh địa | `misty_city_cloaked_statue` | Tượng đá áo choàng, **không mặt** | 3,2 | có | có |
| Thánh địa | `misty_city_stone_lantern` | Đèn đá | 1,6 | có | có |
| Thánh địa | `misty_city_mirror_pedestal` | Bệ đá có khung gương (gương trống) | 1,8 | không | có |

## Hiệu ứng / vòng nổ (không phải prop, nếu đội art có thời gian)

| Món | Dùng ở |
| --- | --- |
| Vòng báo mộ sủi xanh lục, vòng báo máu sủi đỏ | Phòng 11, 24, 44, 14 (đang dùng dáng mạch nước biển Coral, chỉ đổi màu) |
| Pháo hoa hỏng (vòng hổ phách, tia lửa rơi) | Phòng 22 (đang dùng dáng sét đổi màu) |

## Ghi chú cho người tích hợp

- Món "chặn đường = có": `DestructibleProp` có hộp di chuyển ở chân, như bộ thành phố. Món "không": đi xuyên được.
- Món mới nằm trong `NEW_PROPS` của `.claude/skills/misty-swamp-room-art/scripts/make_district_props.py`. Cần thêm hai chỗ:
  - kích thước chân vào `CITY_PROPS` trong `build_swamp_room.py`;
  - món vào `kinds` của layout khu tương ứng.
- Nấm bật cần code nhỏ:
  - đổi ảnh của `GaleBulb` hoặc tạo scene kế thừa;
  - thêm tên EN/VI vào catalog nếu tên hiện trong UI.
