# Ground Misty theo phòng

Từ 13/12/2026, **cả 45 phòng Misty** dùng ground riêng vẽ bằng
`.claude/skills/misty-swamp-room-art/scripts/build_swamp_room.py`: mỗi phòng một ảnh
`assets/sprites/biomes/misty_swamp/ground/rooms/misty_swamp_room_XX_ground.png`, một ảnh shore
`misty_swamp_room_XX_shore.png` và một material `ground/misty_swamp_room_XX_ground.tres`.
Layout của từng phòng nằm ở `.claude/skills/misty-swamp-room-art/scripts/layouts/room_XX.json`
(trừ room_00, chép tay theo bản cũ). ID khớp [layout V2](../world/misty_swamp_layout.md).

Không phòng nào còn dùng `ground/wetland_set/`. Bộ đó đã bị xóa khỏi repo ngày 14/12/2026;
lấy lại từ lịch sử git nếu cần.

| Phòng | Dạng môi trường | Base |
| --- | --- | --- |
| 00, 01, 02, 03, 04, 05, 06, 07, 13, 18, 27, 30, 31, 43 | Đảo Đầm | large |
| 38 | Đảo Đầm | dọc |
| 15 | Đảo Đầm (tạm cho Rừng Rễ Đước, chưa có rễ cao) | large |
| 11, 17, 24, 32, 34, 41, 42 | Bãi Lau Ngập | large |
| 12, 14, 16, 26, 33 | Bãi Bùn Nâu | large |
| 29 | Bãi Bùn Nâu | ngang |
| 21 | Bãi Bùn Nâu | medium |
| 08, 09, 10 | Hốc Phát Sáng | medium |
| 35 | Hốc Phát Sáng | large |
| 19, 20, 25 | Vườn Nấm Độc | large |
| 28, 36, 37, 39, 40, 44 | Thành Phố Bị Bỏ Quên | large |
| 22, 23 | Thành Phố Bị Bỏ Quên | medium |

Ghi chú các phòng dựng lại ngày 13/12/2026:

- 03 và 05 (lối vào và Tâm Đầm của boss) dùng Đảo Đầm tối hơn: nắng và ambient yếu hơn, viền
  tối dày hơn, sương 0,30–0,34. Phần của room 05 đã thay ngày 23/12/2026 (ngay dưới).
- 05 dựng lại thành đấu trường ngày 23/12/2026: sân đất nén bán kính 12 m, không cây hay vũng
  trong vùng boss di chuyển (x ±13,5, z −13…13,5) và không cây ở bờ nam, để tán cây không che
  Foxy. Ánh sáng nâng bằng mức chuẩn của Đảo Đầm để đọc rõ vùng báo. Cột đá, tường thấp và gạch
  vụn đứng ngoài vùng đó. Hai mảng sương dày lùi ra góc tây nam và đông nam.
- 13 sương 0,38 (Gimmick sương dày), 14 sương 0,34 (bùn trong sương).

## Thành phố bị bỏ quên (room 22 trở đi)

Từ room 22, Misty là một thành phố cũ đã chìm vào đầm. Đồ vật kể lại nơi này từng là gì; không
thêm chữ, chỉ để người chơi tự nhìn ra.

| Đồ vật | Gợi ý cho người chơi | Phòng dùng nhiều |
| --- | --- | --- |
| Nhà sàn, hàng rào, giếng có mái, đèn đường, thùng hàng, dây phơi quần áo, xe đẩy đổ | Đầm lầy từng là nơi sinh sống bình thường | 24, 29, 30, 31, 32, 34, 36, 37, 41, 42, 44 |
| Luống thảo dược | Công dụng của thực vật và nghề điều chế thuốc | 22, 25, 34, 41 |
| Bàn bào chế, kệ sách nghiên cứu (sách, lọ nhãn, bình mẫu vật), nồi nấu thuốc | Chấp niệm nghiên cứu của bà Croak | 22, 25, 35, 43 |
| Lều đổ, rương đồ, hành lý bỏ lại (rương quai, bao vỡ, gói đồ buộc gậy) | Những người đến đảo trong hoàn cảnh khó khăn | 24, 25, 28, 29, 32, 33, 34, 39, 41, 42, 44 |
| Nôi, búp bê vải, thuyền đồ chơi, ngựa gỗ bập bênh, khối gỗ, bóng, áo trẻ con trên dây phơi, giường bệnh, chậu nước | Tình mẫu tử và hy vọng | 28, 30, 36, 37, 39 |
| Tường đổ, cột gãy, vòm cửa, tường nhà bị rễ đầm nuốt, cây mọc trùm lên tàn tích | Môi trường biến đổi dưới lời nguyền | 23, 25, 26, 27, 31, 32, 33, 35, 36, 38, 43 |
| Vòm đền gãy, bia đá và bàn thờ khắc dấu lá quanh con mắt (bát lễ, nến tàn), cột | Hòn đảo và sức mạnh ban điều ước | 27, 35, 38, 40 |

### Từ ngoại ô vào trung tâm

Thành phố dày dần theo đường người chơi đi: phòng gần cửa vào Misty (room 00) là ngoại ô, càng
phải qua nhiều phòng mới tới thì càng nhiều nhà đá, đường lát và càng ít cây; trong cùng là đền
cổ ở room 40. Vành đai tính theo số phòng phải đi qua từ room 00.

| Vành | Phòng | Đồ vật chính | Số món ngẫu nhiên | Đường lát | Cây tràm tối đa |
| --- | --- | --- | --- | --- | --- |
| Ngoại ô | 29, 24, 30, 41, 31, 32 | Hàng rào, luống thuốc, lều, hành lý, xe đẩy: ruộng vườn và người mới đến dựng trại | 5 | Gần như không (0,1) | Giữ theo dạng |
| Vành ngoài | 33, 34, 25, 26, 38, 42 | Nhà sàn thưa, hàng rào, dây phơi, vài đoạn tường thấp | 7 | 0,3 | 28 |
| Khu dân cư | 35, 43, 27, 36, 22, 37 | Nhà sàn xen nhà đá, tường, vòm cửa, đèn đường, đồ chơi, giếng | 9 (Medium 7) | 0,55 | 24 (35 giữ 30 cho hốc sáng) |
| Nội thành | 23, 39, 28, 44 | Tường đá dày, vòm cửa, tường bị rễ nuốt, cột, kệ sách; sân lát đá ở giữa phòng | 11 (Medium 9) | 0,75 | 20 |
| Trung tâm | 40 | Đền cổ: vòm, bàn thờ, bia, hàng cột; quảng trường lát đá | 12 | 0,9 | 18 |

**Bổ sung 25/12/2026:** từ khi có cổng Đèn Sao ở 35, mọi phòng sau cổng là thành phố. Các phòng trước
đây không có đồ (08, 07, 13, 23) hoặc ít đồ (17, 02, 39, 44, 14, 18, 10, 03) đã thêm tường, cửa vòm, đèn
đường và đường lát theo màu của từng khu, bớt cây để giữ số draw call. 05 và 21 giữ nguyên.

Mỗi phòng vẫn giữ chuyện riêng của nó (khóa `city.kinds` cộng thêm, `city.fixed`): 22 tiệm thuốc,
36 và 39 góc mẹ con và giường bệnh, 37 giếng làng, 28 và 39 người lánh nạn dựng lều giữa nhà đá
đổ, 27/38/43 miếu nhỏ có bia hoặc bàn thờ. Script cấu hình: khóa `city.ring` trong layout chỉ để
ghi nhận; số liệu nằm ở `count`, `kinds`, `street`, `plazas` và `forest.count`.

- Mọi món đều là `DestructibleProp` **phá được** (đá: tiếng đá, 25% rơi Đá cuội; gỗ: tiếng gỗ,
  25% rơi Khúc gỗ), nằm rải rác trên đất khô, không chắn đường, cửa, sân Raid hay nội dung.
  Món lớn chặn đường đi; đống gạch vụn đi xuyên được.
- Nền vẽ thêm **đường lát đá vỡ** dọc lối mòn và **nền đá** dưới các món bằng đá; quảng trường
  đền ở room 40.
- Room 24 và 42 (gần như toàn nước) cho nhà sàn và hàng rào đứng trong nước nông; gốc chìm vào
  nước bằng `water_contact` như cây tràm.
- Dấu khắc lá quanh con mắt chỉ là hình trang trí, không có chữ hay lời giải thích. Không thêm
  chi tiết về Seraphina, con bà hay nguồn gốc lời nguyền khi người phụ trách lore chưa duyệt.
- Bộ prop gồm 28 món (40 ảnh tính cả bản `_b`), dùng bộ PNG đã duyệt ngày 16/12/2026;
  không sinh lại bằng bộ vẽ cũ. Chân và collider được đo riêng từng ảnh trong
  [`misty_city_prop_geometry.json`](misty_city_prop_geometry.json). Danh sách món
  của từng phòng nằm ở khóa `city.kinds` trong layout. Số món mỗi phòng (`city.count`) giữ như
  cũ để không tăng draw call.
