# Ground Misty theo phòng

Room 00 dùng mẫu 05. Các room Large và Medium còn lại có mẫu cố định lưu trong scene.
Hai phòng ngang và dọc dùng texture riêng. ID dưới đây khớp [layout V2](../world/misty_swamp_layout.md).

| Room | Loại nền | Mẫu |
| --- | --- | --- |
| 00 | large | 05 |
| 01 | large | 01 (đã thay, xem bên dưới) |
| 02 | large | 06 |
| 03 | large | 05 |
| 04 | large | 03 |
| 05 | medium | 05 |
| 06 | large | 06 |
| 07 | large | 07 |
| 08 | medium | 01 (đã thay, xem bên dưới) |
| 09 | medium | 10 |
| 10 | medium | 10 |
| 11 | large | 02 |
| 12 | large | 09 |
| 13 | large | 01 |
| 14 | large | 08 |
| 15 | large | 10 (đã thay, xem bên dưới) |
| 16 | large | 02 |
| 17 | large | 08 |
| 18 | large | 10 |
| 19 | large | 05 |
| 20 | large | 07 |
| 21 | medium | 07 (đã thay, xem bên dưới) |
| 22 | medium | 06 |
| 23 | medium | 06 |
| 24 | large | 01 |
| 25 | large | 03 (đã thay, xem bên dưới) |
| 26 | large | 09 |
| 27 | large | 01 |
| 28 | large | 04 |
| 30 | large | 09 |
| 31 | large | 03 (đã thay, xem bên dưới) |
| 32 | large | 04 (đã thay, xem bên dưới) |
| 33 | large | 02 |
| 34 | large | 04 |
| 35 | large | 09 |
| 36 | large | 02 |
| 37 | large | 07 |
| 39 | large | 04 |
| 40 | large | 08 |
| 41 | large | 03 (đã thay, xem bên dưới) |
| 42 | large | 08 (đã thay, xem bên dưới) |
| 43 | large | 02 |
| 44 | large | 05 |

| Phòng riêng | Ground |
| --- | --- |
| 29 ngang | wetland_set/misty_swamp_wetland_horizontal_01.png |
| 38 dọc | wetland_set/misty_swamp_wetland_vertical_01.png |

## Phòng đã có ground riêng (không còn dùng wetland_set)

Ground vẽ bằng `.claude/skills/misty-swamp-room-art/scripts/build_swamp_room.py`, mỗi phòng một
ảnh `assets/sprites/biomes/misty_swamp/ground/rooms/misty_swamp_room_XX_ground.png` và một
material `ground/misty_swamp_room_XX_ground.tres`.

| Phòng | Dạng môi trường | Base |
| --- | --- | --- |
| 00, 01, 30, 31 | Đảo Đầm | large |
| 15 | Đảo Đầm (tạm cho Rừng Rễ Đước, chưa có rễ cao) | large |
| 11, 24, 32, 41, 42 | Bãi Lau Ngập | large |
| 29 | Bãi Bùn Nâu | ngang |
| 21 | Bãi Bùn Nâu | medium |
| 08, 09 | Hốc Phát Sáng | medium |
| 19, 25 | Vườn Nấm Độc | large |
