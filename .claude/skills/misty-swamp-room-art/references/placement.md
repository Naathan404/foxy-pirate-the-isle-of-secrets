# Đặt quái và gimmick trong phòng Misty Swamp

Designer chốt **cái gì có trong phòng** (loại và số quái, cơ chế, phần thưởng) trong
`docs/world/misty_swamp_layout.md`. Tài liệu này quy định **đặt ở đâu và nối thế nào**. Hành vi
và số liệu cơ chế: `docs/world/fog.md`; Raid: `docs/systems/raid_room.md` và skill `raid-room`.

Layout không ghi số quái hoặc phần thưởng thì hỏi người dùng, không tự thêm. Quy tắc M2–M5 mượn
từ tài liệu đặt quái Coral; người dùng chưa duyệt riêng cho Misty.

## Trình tự

1. Đọc dòng của phòng trong layout: quái, cơ chế, rương, cờ.
2. Đặt thứ cố định trước: trụ, khóa cửa, rương. Rồi bùn và sương. Rồi cây tương tác. Quái sau
   cùng, vì vị trí quái phụ thuộc mọi thứ trên.
3. Khai báo lại vị trí cho cảnh trí: probe phòng, chạy lại `build_swamp_room.py` (SKILL.md, mục
   "Cách áp một dạng") để cây và vũng tránh quái, trụ, hoa. Phòng chưa dựng art thì bỏ bước này.
4. Chạy kiểm tra:

   ```bash
   godot --headless --path . --script res://.claude/skills/misty-swamp-room-art/scripts/godot/check_misty_placement.gd -- res://world/biomes/misty_swamp/map/room_XX.tscn
   ```

   `FAIL` phải sửa hoặc giải thích với người dùng; `WARN` là chỗ cần cân nhắc. Phòng Raid chạy
   thêm một lượt đánh thử: `check_raid.gd` chạy được cả Raid bị động lẫn Raid gọi bằng trụ.
5. Chơi thử: vào từng cửa, đứng yên 2 giây, không bị đánh; chém được mọi trụ và cây; điều kiện
   mở rương và cửa chạy đúng, vào lại phòng vẫn giữ.

## Quái

### Số liệu (đọc từ scene; đổi chỉ số thì sửa bảng)

| Quái | Scene (`gameplay/enemies/`) | Phát hiện | Di chuyển | Hợp để |
| --- | --- | --- | --- | --- |
| Nấm | `mushroom/mushroom.tscn` | 6 m (tỉnh ngay trong 4,2 m) | Nhảy, trong 12 m quanh điểm sinh; thả mây độc 2,6 m | Ép Foxy rời chỗ đứng |
| Nấm tinh anh | `mushroom/elite_mushroom.tscn` | 9 m | Chạy bọc sườn, phun luồng bào tử xa 2,8–8,8 m, gọi trứng khi yếu | Canh rương, đợt cuối; cần sân rộng |
| Dây Leo | `venom_vine/venom_vine.tscn` | 6,5 m | Đứng yên, ném độc 1,6–6,2 m, chui né ngắn | Khống chế một khoảng đất, một lối rẽ |
| Dây Leo tinh anh | `venom_vine/elite_venom_vine.tscn` | 10 m | Chui rồi trồi chỗ khác cách Foxy 5,4–10,6 m; bắn 9,2 m | Phòng lớn, thoáng |
| Đom Đóm | `firefly/firefly.tscn` | 7,5 m | Bay, chỉ đánh trúng khi hạ cánh; thả vùng độc | Buộc Foxy chờ và đổi vị trí |

Bùn chỉ làm chậm và khóa Dash của **Foxy**, không ảnh hưởng quái.

### Quy tắc

| Mã | Quy tắc | Kiểm |
| --- | --- | --- |
| M1 | Phòng `safe_room` (Checkpoint) và phòng NPC không có quái | Script (`safe_room`) |
| M2 | Cách điểm vào của mọi cửa mở và chỗ hồi sinh ở lửa trại ≥ tầm phát hiện + 1 m (Nấm 7, Dây Leo 7,5, Đom Đóm 8,5, Nấm tinh anh 10, Dây Leo tinh anh 11) | Script |
| M3 | Đứng trên đảo (không trên cầu), còn ≥ 2 m đất mỗi phía, cách vật chặn ≥ 1,5 m | Script |
| M4 | Hai quái cách nhau ≥ 3 m | Script |
| M5 | Elite canh mục tiêu, xa cửa vào; không đặt hai elite sát nhau trừ khi layout yêu cầu | Mắt |
| M6 | Quái đứng trong bùn là lựa chọn có chủ ý: Foxy phải có lối khô để áp sát hoặc cây Bông Bật Gió trong tầm | Script cảnh báo |
| M7 | Dây Leo đặt cạnh lối đi, không chặn ngay giữa cửa ngách; đừng để hai Dây Leo phủ độc kín cùng một lối bắt buộc | Mắt |
| M8 | Trong sương dày, quái đi trên nước nông lộ bằng gợn đỏ: đặt vũng giữa quái và lối vào để người chơi đọc được. Đom Đóm và Dây Leo đang chui không để lại gợn, nên đặt chúng gần đèn | Mắt |
| M9 | Trộn quái đứng yên (Dây Leo) với quái đuổi (Nấm) để người chơi phải di chuyển; phòng giữa dạy từng loại trước khi trộn ba loại | Mắt |

### Cách viết trong scene

- Đặt dưới node `RoomEnemies`, tên ổn định (`Mushroom1`, `Vine3`, `Firefly2`,
  `EliteMushroom4`). Phòng nhớ quái đã chết theo đường dẫn node, nên **không đổi tên** sau khi
  phát hành và không đặt quái làm con của prop phá được.
- `position.y` bằng mặt sàn: Large ≈ 0,294; Medium, ngang, dọc ≈ 0,252.
- Quái của đợt Raid không đặt tay: khai trong `RaidWave` (xem "Raid" bên dưới).

## Gimmick

### Quy tắc chung

| Mã | Quy tắc | Kiểm |
| --- | --- | --- |
| G1 | Trụ, đèn, cây tương tác đứng trên đất, ngoài `MudZone`. Cây được phép đứng trong nước nông | Script |
| G2 | Cách điểm vào mỗi cửa ≥ 3 m (chúng có thân chặn đường) | Script |
| G3 | Mỗi cơ chế mới xuất hiện lần đầu ở chỗ an toàn: thử được, sai không mất nhiều | Mắt |
| G4 | Luôn có đường hoàn thành khi không dùng gimmick có lợi, hoặc gimmick đó mọc lại (`respawn_seconds` > 0). Không để người chơi kẹt | Mắt |
| G5 | Phòng Raid có bùn: quái phải trồi trên đất khô (`misty_dry_raid_spawner.gd`) | Script cảnh báo |
| G6 | Cờ (`open_flag`, `completion_flag`, `stage_id`) là duy nhất toàn game, dạng `misty_room_XX_…`; không đổi sau khi phát hành | Mắt |

### Bùn (`world/gimmick/mud/mud_zone.tscn`)

- Còn 30% tốc độ, khóa Dash. Đặt sát mặt đất (`y` ≈ mặt sàn).
- **Mảng nhỏ** (phòng 11, 19, 33, 34): mỗi mảng một node, chỉnh `size` khoảng 4–9 × 3–6 m,
  `auto_merge_nearby = false`, `terrain_style = 1`, `player` trỏ tới Foxy; gom dưới
  `MudPatches` hoặc `MudZones`.
- **Cánh đồng bùn** (21, 26, 29): một node, `size = (2, 2)`, `extra_circles` là danh sách
  `Vector3(x, z, bán_kính)` tính từ node, `metaball_smoothness_meters` ≈ 0,65. Chừa các hốc khô
  làm chỗ nghỉ.
- Mức che theo layout (ví dụ "khoảng 60% nền"). Luôn chừa tuyến khô nối các cửa, trừ khi phòng
  cố ý buộc dùng Bông Bật Gió; khi đó áp G4.

### Sương

| Loại | Scene | Dùng cho | Đặt |
| --- | --- | --- | --- |
| Sương nhẹ | `fog/ambient_fog_cloud.tscn` | Không khí, định hướng | Một node ở `(0, 0, 8)`; `fog_density` 0,38–0,65 |
| Sương dày | `fog/dense_fog_zone.tscn` | Che giao tranh (25, 27), khúc ngoặt (13) | `size` phủ đúng khu cần che; để hở cửa vào nếu muốn người chơi thấy trước |

Phòng sương dày cần ít nhất một cách nhìn: đèn, Hạt Soi Sáng, gợn nước hoặc mốc cảnh quan.

### Cây tương tác (`world/gimmick/swamp_flora/`)

Mỗi cây vỡ sau 3 đòn, tác động lên Foxy rồi mọc lại.

| Cây | Tác dụng | Đặt ở |
| --- | --- | --- |
| Bông Bật Gió `gale_bulb.tscn` (**phòng nào có bùn cũng phải có**, thường mỗi cửa một bông; giữ tốc độ mặc định 1,3) | Chạy nhanh hơn 30%, lội và Dash trên bùn, không bị quái làm chậm | Đất khô **ngay trước** bãi bùn, phía người chơi đi tới. Bãi dài thì thêm một cây ở hốc khô giữa chừng. Thời gian (`speed_boost_duration_seconds`) đủ đi hết đoạn bùn |
| Hạt Soi Sáng `luminous_bloom.tscn` | Tan sương một lúc | Ở mép hoặc giữa vùng sương dày, thấy được từ cửa vào |
| Bầu Nổ `blast_gourd.tscn` | Đánh 1 lần: quả bay và nổ, chỉ đau quái | Phòng Raid và phòng quái khó, đất khô quanh sân đánh, chừa đường bắn thoáng |

Số liệu mặc định ở `fog.md`; phòng được phép chỉnh trên instance, ghi lý do vào layout.

### Trụ, khóa cửa, rương (`world/gimmick/misty_mechanisms/`)

| Thứ | Cách hoạt động | Nối |
| --- | --- | --- |
| Trụ Duy Trì `misty_sustain_pillar.tscn` | Sáng `light_seconds` sau mỗi đòn; `required_weapon` giới hạn vũ khí | Đưa vào `sustain_pillars` của Trụ Đồng Bộ hoặc `RoomReward`. Khoảng cách giữa các trụ phải đi hoặc bắn kịp trong thời gian sáng |
| Trụ Dồn Lực `misty_burst_pillar.tscn` | Cần `required_damage` trong `window_seconds`. Dao ban đầu chỉ gây khoảng 4,5 sát thương trong 1 giây, 6 trong 2 giây, 8 trong 3 giây: đừng đòi hơn | Đưa vào `burst_pillars`; chỗ đứng rộng quanh trụ |
| Trụ Đồng Bộ `misty_sync_pillar.tscn` | Đủ mọi điều kiện thì mở `exit_seal`, đặt cờ, sinh rương | `sustain_pillars` / `burst_pillars` / `guardian_pillars`, `exit_seal`, `completion_flag`, `chest_scene` + `chest_marker` |
| Trụ gọi Raid | Chém để bắt đầu trận | Instance `misty_sync_pillar.tscn`, đổi `script` sang `misty_raid_pillar.gd`, gán `stage` |
| Trụ Hộ Mệnh `misty_guardian_pillar.tscn` | Thủ trụ `defense_seconds` giây | `defense_waves`, `spawn_offsets` tính từ trụ, `lockdown_room`, `reward_scene` + `reward_marker`; sân khô và thoáng bốn phía |
| Đèn Soi Sương `misty_fog_lantern.tscn` | Đòn Foxy bật/tắt, đòn quái dập | `light_radius_meters` mặc định 5; phòng sương dày đang dùng 7,5–11. Đặt trên hướng quái tiến vào |
| `ExitSeal` (`world/gimmick/progression/exit_seal.gd`) | Đóng một cửa tới khi mở | `room`, `exit` (Bắc 1, Đông 2, Nam 4, Tây 8), `open_flag`, `hide_path_while_sealed` cho lối bí mật |
| `RoomReward` (`misty_room_reward.gd`) | Sinh một rương khi đủ điều kiện | `Marker3D` đặt đúng chỗ rương (đất khô, thoáng); `enemies`, `sustain_pillars`, `exit_seal`, `sync_pillar`, `completion_flag`, vàng và vật phẩm. Điều kiện là trụ mà không khóa cửa thì dùng `sync_pillar` (room_30) |

Gimmick không có chữ nổi: trạng thái đọc qua vòng dưới chân và thẻ phím của `GimmickCue`
([`docs/world/gimmick_cues.md`](../../../../docs/world/gimmick_cues.md)). Không đặt đồ trang trí
cùng hình với gimmick của phòng.

### Raid

Làm theo skill `raid-room`, thêm các điểm riêng của Misty:

- Ba kiểu kích hoạt; layout chốt phòng nào dùng kiểu nào:
  - **Trụ Hộ Mệnh** (27): chém trụ thì cổng đá (`gates` của trụ) chặn hai cửa; giữ được trụ và mở rương
    thì đá hạ, trụ vỡ thì đá hạ ngay.
  - **Trụ có cổng đá** (21, 24, 25, 26): vào phòng thì mọi cửa trừ cửa đi vào bị chặn, chém trụ thì
    chặn hết (`Raid/EntrySeal`, `connections.md` mục 2b).
  - **Bị động, chặn đá** (kiểu Coral): `EntryArea` lùi 7 m khỏi mép cửa, một `RaidBoulderGate`
    mỗi cửa mở, không có trụ. Số đo và cách đặt ở `connections.md` mục 2.
- `Raid/Spawner` đặt `spawn_ground` là `Environment/BaseGround/StaticBody3D`.
- Có bùn hoặc nước (G5): dùng `misty_dry_raid_spawner.gd`, gán `shallow_water`.
  Nó tự né mọi `MudZone` trong phòng. Phòng mẫu: room_26, 21, 24.
- Node `MudZone` có lõi bùn ngay tại gốc theo `size`, kể cả khi dùng `extra_circles`: đừng đặt trụ
  hay rương đúng tâm node.
- `Raid/Reward` (`raid_lockdown.gd`) đặt `reward_position` trên đất khô, không trùng trụ.

### Gimmick tự chạy (`misty_gimmick_clock.gd`)

Node `MistyGimmickClock` gọi `set_off()` của từng gimmick trong danh sách, lần lượt, theo `first_delay_seconds`
và `interval_seconds`. Chỉ đếm khi phòng còn quái sống, nên không quấy lúc Foxy đi qua phòng đã dọn. Gimmick tự
chạy phải báo trước (1,6 giây) và không trừ lượt dùng của người chơi. Đang dùng ở 19, 20, 26, 27; ba vạch giáo ở 14
tự lặp theo nhịp riêng; ổ Tay Bùn ở 11 và 28 do `MistyGimmickClock` gọi. Đặt gimmick trong tầm quái đi tới, không sát mép đảo.

## Mẫu ghép theo loại phòng

Gợi ý khi layout cho phép tự bố trí; nội dung vẫn theo layout.

| Loại | Bố cục |
| --- | --- |
| Dạy cơ chế (29) | Một cơ chế, không quái, cây hỗ trợ ngay trước chỗ cần dùng |
| Gimmick bùn (12, 14) | Tuyến khô vòng xa và tuyến bùn tắt; Bông Bật Gió đầu tuyến tắt |
| Gimmick sương (11, 13) | Sương theo khúc rẽ, mốc nhìn được ở mỗi ngã |
| Mobs (19, 20) | Sân khô giữa phòng, 3–5 quái trộn hai loại, bùn hoặc Túi Bào Tử ở rìa sân |
| Secret (08–10) | Một lối vào, hai quái canh, rương ở cuối, quái cách cửa theo M2 |
| Quiz (15, 30, 41) | Không sương dày trên trụ; thấy được mọi trụ từ chỗ đứng đầu tiên |
| Raid (21–28) | Trụ gọi ở sân khô hoặc vùng kích hoạt bị động có cổng đá; đợt đầu dạy đội hình, đợt cuối mạnh nhất |
