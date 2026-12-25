---
name: misty-swamp-room-art
description: Dựng, trang trí hoặc sửa hình ảnh một phòng Misty Swamp (world/biomes/misty_swamp/map/room_XX.tscn) theo art direction của dự án Foxy Pirate. Dùng skill này mỗi khi người dùng nhắc tới Misty Swamp, đầm lầy, sương mù, room_00…room_44 của Misty, nền bùn/rêu/đất ẩm, nước đầm bao quanh đảo, vũng nước, phòng ngập nước mọc đầy cỏ/rong (Đầm Cỏ Ngập), lá sen, lá bèo, sen hồng, lau sậy, gốc cây mục, rừng tràm, đước, đom đóm, bố cục props, ánh sáng/grade/không khí u tối của đầm lầy, hoặc muốn dựng phòng theo cơ chế Misty (Gimmick bùn/sương, Raid, Quiz trụ, Checkpoint, NPC, Secret, phòng trung gian) hoặc "làm phòng này giống room_00" — kể cả khi họ không nói "art direction". Cũng dùng khi bake nền đầm lầy, sửa mặt nạ ShallowWater, đặt sương (AmbientFogCloud, DenseFogZone) hoặc bùn (MudZone) về mặt hình ảnh, và khi kiểm tra va chạm prop, bóng nhân vật lệch chân hay hiệu năng của một phòng Misty. Cũng dùng khi đặt hoặc sửa quái và gimmick trong phòng Misty: Nấm, Dây Leo, Đom Đóm, bản tinh anh, quái sát cửa, đội hình, bùn, sương, Bông Bật Gió, Hạt Soi Sáng, Túi Bào Tử, đèn, trụ, khóa cửa, rương, hoặc kiểm tra vị trí quái. Cũng dùng khi đặt hoặc kiểm tra cửa nối sang phòng khác (open_exits, destination_scene, cửa hai chiều, bản đồ thế giới), dựng Raid bị động có cổng đá chặn cửa khi vừa vào phòng, hoặc thêm thẻ thông báo tên phòng khi bước vào (Announcement, room banner).
---

# Misty Swamp room art

**Đặt quái hoặc gimmick: đọc [`references/placement.md`](references/placement.md)** (số liệu quái,
quy tắc M1–M9 và G1–G6, cách nối trụ/khóa/rương, script kiểm tra).
**Cửa nối sang phòng khác, Raid chặn đá bị động, thẻ thông báo khi vào phòng: đọc
[`references/connections.md`](references/connections.md)** (khai báo cửa, vị trí mép đảo từng
base, chỗ đặt cổng đá và vùng kích hoạt, thẻ song ngữ, `check_connections.py`). Phần còn lại của
file này là hình ảnh.

Quy trình dựng hình ảnh một phòng Misty Swamp. Camera, quy tắc prop 3D và các script kiểm tra
dùng chung với skill `coral-valley-room-art`; phần nền, nước, cây và không khí là của riêng Misty.

**Phòng mẫu: `world/biomes/misty_swamp/map/room_00.tscn`** (Bến Rừng Sương, Checkpoint, Large).
Từ 13/12/2026 cả 45 phòng đã dựng theo hướng nhìn mới (ground riêng, không còn `wetland_set`).
Phòng mẫu kiểu layout + probe: `layouts/room_30.json` (Large), `room_09.json` (Medium),
`room_37.json` (Large, thành phố bị bỏ quên).

## Concept

GDD §6.4: đầm lầy, sương mù, rừng ngập mặn, u tối; **cảm giác không an toàn, tầm nhìn bị giới
hạn**; địa hình là những dải đất nhỏ, rễ cây, vũng bùn, khoảng bị sương che.

Cách room_00 dựng ra cảm giác đó:

- **Phòng là một đảo đất giữa đầm.** Quanh mép đất là nước đầm đục màu rêu/nâu bùn (cùng cách
  Coral làm biển quanh đảo, đổi màu), không phải khói đen. Người chơi thấy mình bị nước bùn
  bao vây.
- **Rừng tràm dày ở rìa, thưa dần vào giữa.** Tràm 5 biến thể, cao thấp khác nhau; ngoài nước
  có thêm một vòng cây nền mờ dần trong sương để rừng như kéo dài mãi.
- **Đất rêu ẩm có vũng nước vào sâu bên trong:** vũng lớn nhỏ không đều, viền mực, bờ bùn sẫm.
  Lá sen, bèo, vài bông sen trên nước; lau sậy ở bờ; gốc cây mục trong rừng.
- **Đường mòn đất nén sáng hơn một bậc** nối các cửa, đọc được trong sương.
- **Sương, ánh sáng lục xám, gió lá, và vài đám đom đóm** tụ ở chỗ tối, tản ra khi Foxy tới gần.

**Giới hạn của "u tối":** tối nhưng vẫn đọc được. Foxy, đường tới cửa, quái, đạn và cảnh báo
phải tách khỏi nền. Làm tối bằng sắc độ, sương và viền tối ở rìa, không bằng cách giảm tương
phản của thứ người chơi cần nhìn. Cây phía nam đường (gần camera) phải thấp và thưa để không che
Foxy.

## Tài liệu là nguồn quy tắc

| Tài liệu | Quyết định | Chủ sở hữu |
| --- | --- | --- |
| `docs/world/misty_swamp_layout.md` + `misty_swamp_layout.svg` | Loại phòng, cửa, nội dung từng phòng, quái, rương; bố cục tổng thể bản đồ | Game designer |
| `docs/art/misty_swamp_art_direction.md` (**AD**) | Cây, cầu gỗ, base scene; mục "Room 00: hướng mới" | Art |
| `misty_swamp_ground_assignments.md` | Ground riêng của từng phòng (bộ `wetland_set` cũ đã xóa) | Art |
| `docs/world/fog.md` | Sương, bùn, thực vật tương tác (hành vi gameplay) | Gameplay |

Khung phòng của designer là đầu vào. Được tự do đổi vị trí đường mòn, vũng, cây và vị trí
lửa trại/công trình **bên trong phòng**, nhưng cửa mở, đích chuyển cảnh và nội dung bắt buộc
giữ theo layout, và bố cục tổng thể phải khớp `misty_swamp_layout.svg`. Thấy vấn đề (quái sát
cửa, nội dung trái loại phòng) thì báo người dùng, không tự sửa.

Trước khi sửa scene hoặc code, đọc `docs/project/conventions.md` (yêu cầu của `AGENTS.md`).
Quái và gimmick theo `references/placement.md`; số lượng và loại vẫn do layout chốt.

## Vì sao có các quy tắc này

- **Vật có chiều cao vẽ trong texture sàn trông sai** dưới camera nghiêng 45° và Foxy đi đè lên
  được. Thân cây, gốc, lau sậy là prop 3D. Texture nền chỉ chứa vật sát đất: đất, rêu, nước,
  sỏi, lá bẹt, cành khô, chồi cỏ phẳng.
- **Lá sen/bèo nằm phẳng trên nước** nên dùng Sprite3D nằm ngang (axis Y), không phải billboard.
- **Mặt hình và mặt va chạm lệch cao độ** làm Foxy lơ lửng. Mặt sàn Large ≈ **0,294 m**
  (Medium, ngang, dọc ≈ 0,252 m). Chân prop đặt ở đó.
- **Transform của instance thay thế scale gốc của scene prop:** luôn ghi scale tường minh.
- **Override trên node con của instance thiếu `[editable path]` bị editor xóa khi lưu.**
- **Cây cao đứng ngay nam đường che Foxy:** camera nhìn từ nam lên. Vì vậy phía nam đường có
  vùng trống rộng hơn (`south_path_clearance`) và chỉ đặt biến thể thấp (tràm 04).
- **Toạ độ ảnh nền phải lấy từ transform thật của sprite nền.** Room_00 từng dùng công thức đoán
  (tâm z −0,19, 0,035/0,04375 m/px) trong khi sprite thật có tâm z 2,095: mọi thứ lệch 2,3 m,
  nên cây đứng lẫn vào vũng, lá sen nằm trên bờ, gốc cây chìa ra mép đảo. Đo lại khi đổi base.
- **Vật nằm vắt qua mép nước trông sai:** vũng bị đường cắt thẳng, lá nổi đè lên bờ, gốc cây nửa
  trên đất nửa trên nước. Mỗi thứ phải nằm **trọn** một bên: vũng trọn vẹn, lá trọn trên nước,
  gốc cây trọn trên đất hoặc trọn trong nước (khi đó gốc hoà vào nước, mục 5).
- **Shader mới = giật hình lần đầu trên web** (xem ghi chú web stall của dự án). Nước đầm dùng
  lại `coral_lagoon.gdshader`, grade dùng `vintage_overlay.gdshader` có sẵn; không viết shader
  mới cho từng phòng.

## Cơ chế Misty và cách dựng phòng cho phù hợp

Hành vi và số liệu nằm trong `docs/world/fog.md`, `misty_swamp_layout.md` và code trong
`world/gimmick/`; skill này chỉ quyết định **chúng cần gì từ phần hình ảnh**. Không đổi số liệu
cơ chế khi dựng art.

### Các cơ chế hiện có

| Cơ chế | Scene / script | Hành vi (tóm tắt) | Việc của art |
| --- | --- | --- | --- |
| **Nước nông** | `ShallowWater` trong base (`world/gimmick/shallow_water/`) | Mặt nạ ô 0,25 m; gợn xanh cho Foxy, gợn đỏ cho quái; không đổi tốc độ, Dash, va chạm | Script build ghi `water_cell_runs` khớp vũng vẽ |
| **Bùn** | `mud_zone.tscn` (`world/gimmick/mud/`) | Còn 30% tốc độ, khóa Dash; bãi tròn `extra_circles`; tự vẽ bề mặt bùn | **MudZone tự vẽ bùn.** Không đặt vũng lên bùn; giữ vùng bùn khỏi `ponds` |
| **Sương** | `ambient_fog_cloud.tscn`, `dense_fog_zone.tscn` | Che tầm nhìn; `LuminousBloom` tan sương tạm thời | Nền vẫn đọc được trong sương; chỉnh bằng `fog_density`, `size`, `fog_height` |
| **Thực vật tương tác** | `luminous_bloom`, `gale_bulb`, `blast_gourd` (`world/gimmick/swamp_flora/`) | Tan sương, lướt trên bùn, bầu nổ bắn vào quái; chặn đường tới khi bị đánh vỡ | Đặt trên đất khô, chừa chỗ tiếp cận; thêm vào `keep_clear` |
| **Đèn Soi Sương** | `misty_fog_lantern.tscn` | Sáng/tắt theo đòn; quái dập đèn; bán kính 5 m | Đặt dọc lối quái; không đặt đom đóm ngay cạnh để không lẫn tín hiệu |
| **Trụ cơ chế** | `misty_sync_pillar`, `sustain`, `burst`, `guardian`, `encounter/raid pillar` | Đồng Bộ, Duy Trì, Dồn Lực, Hộ Mệnh, trụ Raid | Nền khô phẳng quanh trụ, đường tới rõ; thêm vào `clearings` |
| **Raid** | `RaidStage`, `RaidGroundSpawner` / `MistyDryRaidSpawner`, `RaidLockdown`, `Reward`, `RaidBoulderGate` | Gọi bằng trụ (có thể kèm cổng đá chặn trước mọi cửa trừ cửa đi vào, `RaidEntrySeal`), hoặc bị động: vào sâu trong phòng thì cổng đá chặn mọi cửa; quái chui lên **chỉ trên đất khô** | `clearings` đủ rộng cho đợt quái; không để cây chắn điểm sinh; `keep_clear` chỗ cổng đá (`references/connections.md`) |
| **Khóa cửa / Secret** | `ExitSeal`, `MistyRoomReward`, `completion_flag` | Cửa niêm phong, rương, cờ | Giữ nguyên tên node và cờ |
| **Thẻ tên phòng** | `Announcement` (`ui/room_banner/room_announcement.gd`) | Thẻ tên phòng mỗi lần vào; thẻ nguy hiểm im sau khi Raid dọn | Chỉ phòng đặc biệt; EN + VI trong catalog (`references/connections.md`) |
| **Tài nguyên** | `Harvestables` (sonneratia, dương xỉ, đá) | Thu hoạch | Cách biên va chạm nền ≥ 3 m; thêm vào `keep_clear` |
| **NPC / công trình** | `MushroomNpc`, `CheckpointWaystone`, `Campfire`, rương | Cửa hàng, hồi sinh, dịch chuyển | Khoảng trống quanh; thêm vào `clearings`/`keep_clear` |
| **Hố chui** | `world/gimmick/misty_mechanisms/misty_burrow_hole.tscn` | Tương tác ("Chui vào") thì màn hình khép quanh Foxy và mở ở hố `partner`; hai chiều, không mất máu; `cover` (vật phá được) chặn hố tới khi bị phá, vành hố vẫn ló ra làm gợi ý, nhớ qua các lần vào phòng | Hố nằm phẳng trên đất khô, cách bờ ≥ 3 m; probe tự giữ chỗ; ảnh `props/misty_burrow_hole.png` |
| **Cầu nâng** | `misty_raising_bridge.tscn` | Chìm dưới kênh, khối chặn đóng khe; nổi lên khi `sync_pillar` hoàn tất, giữ theo `open_flag` | Khai `bridges` trong layout khớp vị trí; dài 7 m, rộng 3,2 m, ván dọc trục Z |
| **Đèn sao, mảnh đèn** | `world/gimmick/star_lantern/` ([tài liệu](../../../docs/systems/misty_star_lantern.md)) | Mục tiêu xuyên suốt: 5 bệ mảnh ở 24 12 36 27 37, đèn lớn chặn cửa tây 02, đèn nhỏ ở 00 | Bệ cách rương/trụ ≥ 3 m; quanh đèn không đặt cây che sao |
| **Trò riêng phòng ngoài khu** | `misty_shy_bloom` (04), `misty_living_fog` (13), `misty_hornet_nest` (21), `misty_root_knot` (26), `misty_firefly_guide` (32) | Luật: `docs/world/misty_new_gimmicks.md`, mục "Phòng ngoài khu" | Đất khô quanh tổ ong và bướu rễ; điểm dừng của đom đóm phải đi bộ tới được |
| **Quái** | Nấm, Nấm tinh anh, Đom Đóm (quái), Dây Leo | Dây Leo và Đom Đóm chui đất; gợn nước đỏ lộ vị trí | Đom đóm trang trí phải nhỏ, vàng lục, không đỏ, để không bị nhầm với quái |

**Chỉ dẫn:** mọi gimmick có node `Cue` (`docs/world/gimmick_cues.md`): vòng vàng = đánh, vòng
xanh = bước vào, vùng đỏ = tránh. Không thêm `Label3D`, không để đồ trang trí trùng hình gimmick.

### Quy tắc chung

1. **Ba lớp không chồng nhau tùy tiện:** nước (vũng), bùn (`MudZone`), đất khô. Mọi thứ cần
   đứng (trụ, điểm sinh quái, NPC, lửa trại) nằm trên đất khô.
2. **Luôn chừa tuyến khô** nối các cửa mở. Đường trong layout không được cắt qua vũng.
3. **Sương không thay thế đọc đường:** phòng sương dày (13, 14, 25, 27) càng cần đường sáng,
   mốc cảnh quan và đèn/hạt sáng đặt có chủ ý.
4. **Thứ tự node:** nội dung cố định (`Campfire`, `CheckpointWaystone`, `ShallowWater`,
   `RoomAtmosphere`, `AmbientFog`, `Harvestables`, trụ, `Raid`) rồi tới năm nhóm do script sinh
   (`Forest`, `Backdrop`, `WaterPlants`, `SwampProps`, `Fireflies`) ở cuối.

### Công thức theo loại phòng

Số liệu (phần trăm bùn, số trụ, đợt quái) lấy từ layout; đây chỉ là hướng dẫn art.

| Loại (ID) | Cần có về hình | Lưu ý |
| --- | --- | --- |
| Checkpoint (00–03) | Sân đất nén quanh `Campfire` (`clearings`), ánh lửa nổi trên nền lạnh; 00 và 01 có `CheckpointWaystone` | `safe_room`, sương nhẹ; 00 là phòng mẫu |
| Tài nguyên (04) | Bãi khô rộng cho 5 cây đước gỗ và 7 đá, cách mép nền ≥ 3 m | Vũng ở rìa |
| NPC (06, 07) | Khoảng đất trống quanh NPC; lều/vật dụng làm dấu ấn | Không sát bùn/vũng |
| Secret (08–10) | Hốc kín, rừng khép, đom đóm hoặc điểm sáng dẫn mắt tới rương | Cuối nhánh, một cửa |
| Gimmick (11–14) | 11: lau sậy làm mốc; 12: dải bùn xen rễ, bờ khô; 13: sương dày, rễ dẫn đường; 14: bùn trong sương | Bùn do `MudZone` |
| Quiz (15–18) | Trụ có chỗ đứng, tầm bắn, đường tới rõ | Không che trụ bằng cây hoặc sương dày |
| Mobs (19–20) | Sân đánh khô đủ rộng; 20: quái đọc được trong sương | Thực vật tương tác không nằm trên đường chạy chính |
| Raid (21–28) | Sân khô cho trụ hoặc vùng kích hoạt và điểm sinh; bùn theo layout; 25 và 27 có Đèn Soi Sương; Raid bị động có cổng đá ở mỗi cửa | Theo skill `raid-room`, áp luật đất khô; kiểu kích hoạt theo layout |
| Trung gian (29–44) | Nối đường, bìa rừng, **một dấu mốc nhớ được** (minimap) | 29 ngang, 38 dọc: base khác (mục 4) |
| Boss (05) | Sân rộng | Chưa có tài liệu; hỏi người dùng |

## Dạng môi trường theo vùng

Để 45 phòng không giống nhau, mỗi phòng thuộc một **dạng môi trường**. Đây là bản đề xuất
(người dùng chưa duyệt từng dạng). Dạng đang dùng của từng phòng:
`docs/art/misty_swamp_ground_assignments.md`. Rừng Rễ Đước, Bến Bỏ Hoang và Tâm Đầm chưa có
asset riêng: các phòng đó dùng Đảo Đầm (03, 05 bản tối hơn) hoặc dạng gần nhất. Vị trí ô lấy từ
`misty_swamp_layout.md`.

### Thành phố bị bỏ quên (room 22 trở đi)

Người dùng chốt (13/12/2026): sau 22 phòng đầu, Misty là **thành phố bị bỏ quên**. Đồ thành phố
là `DestructibleProp` **phá được, rải rác khắp map** (đất khô), không phải một khu tập trung.

- Prop: `world/biomes/misty_swamp/objects/city/misty_city_*.tscn`, dùng 40 ảnh đã được duyệt
  trong `assets/sprites/biomes/misty_swamp/props/city/`. Không sinh lại ảnh hoặc scene bằng
  bộ vẽ cũ. Số đo từng ảnh: `docs/art/misty_city_prop_geometry.json`. Đá:
  tiếng đá, 25% rơi Đá cuội; gỗ: tiếng gỗ, 25% rơi Khúc gỗ. Món lớn chặn đường, gạch vụn đi
  xuyên. Dùng vật liệu gió tĩnh như gốc cây mục nên gốc chìm được vào nước/bùn.
- Layout khóa `city`: `count` + `kinds` (trọng số), `fixed` `[[kind, x, z, scale?]]` cho dấu
  mốc, `street` (tỉ lệ điểm lối mòn có đá lát vỡ), `plazas` `[[x, z, r]]` (sân lát đá),
  `water_kinds` (món được đứng trong vũng: phòng ngập). Món `fixed` bị chặn thì builder tự dời
  sang chỗ trống gần nhất trong 5 m và in "moved to"; chép toạ độ mới vào layout. Chỉ bỏ hẳn
  (in "skipped") khi không còn chỗ.
- Ý nghĩa kể chuyện (nhà dân, vườn thuốc, bàn bào chế, lều bỏ lại, nôi và giường bệnh, tàn
  tích bị cây trùm, đền cổ): bảng trong `misty_swamp_ground_assignments.md`. Chỉ kể bằng hình,
  không thêm chữ, không thêm chi tiết lore chưa duyệt.
- Dạng `thanh_pho` trong `themes.json` cho các phòng cũ dựng lại; các phòng đã có dạng khác
  chỉ thêm khóa `city`.
- **Ngoại ô → trung tâm** (người dùng chốt 13/12/2026): mật độ kiến trúc tăng theo số phòng phải
  đi qua từ room 00. Ngoại ô (29, 24, 30, 41, 31, 32) chỉ có vườn, rào, lều, hành lý; vành ngoài
  nhà sàn thưa; khu dân cư xen nhà đá; nội thành (23, 39, 28, 44) tường đá dày, sân lát; trung tâm
  là đền room 40. Bảng số liệu ở `misty_swamp_ground_assignments.md`. Phòng mới phải xếp vào
  đúng vành rồi mới cộng thêm đồ kể chuyện riêng; vành trong ít cây hơn để bù draw call.
- 28 món: tường (a, b, thấp, bị rễ nuốt), cột (đứng, ngắn, đổ), vòm cửa, giếng có mái, bia, nhà
  sàn, rào, luống thuốc, thùng hàng, lều, bàn bào chế, kệ sách, nồi thuốc, nôi, đồ chơi, giường
  bệnh, hành lý, xe đẩy, dây phơi, đèn đường, bàn thờ, vòm đền, gạch vụn.

### Mười khu theo cốt truyện (người dùng chốt 18/12/2026, thay hai mục dưới cho 30 phòng)

Bảng phòng và lý do: mục "Đề xuất khu theo cốt truyện và lối nối mới" của
`misty_swamp_layout.md`. Người dùng muốn **vào là biết ngay đây là nội dung khác**, nên các khu
được **đổi hẳn bảng màu**, không còn "lệch một chút". 14 phòng đầm lầy còn lại vẫn theo quy tắc
bên dưới. Dạng trong `themes.json`:

| Dạng | Phòng | Cách tạo khác biệt hiện có |
| --- | --- | --- |
| `nghia_dia` | 11, 24, 41 | Xám tro, nước gần đen, nấm lân quang lục; bia đá, cột đổ, hành lý |
| `ruong_hoang` | 19, 31, 15 | Vàng rơm, nắng ấm, nhiều sậy, ít cây; rào, luống, xe, lều |
| `cong_vien` | 01, 33, 16 | Cỏ xanh sáng, đường lát; cột, giếng, tường thấp, đèn |
| `nha_san` | 34, 25, 12 | Gỗ xám bạc, nước chàm; nhà sàn đứng trong nước (`water_kinds`) |
| `le_hoi` | 35, 36, 22 | Đất nâu đỏ, ánh hổ phách; đèn đường, lều, dây phơi, xe |
| `xom_phai` | 20, 37, 07 | Toàn xám, grade bão hoà 0,42 (Foxy cũng nhạt đi: cần asset xám riêng) |
| `rung_khong_lo` | 17, 02, 39 | Rêu tối, `tree_scale` 1,55; tường rễ |
| `ho_mau` | 44, 14, 18 | Đất nâu gỉ, **nước quanh đảo đỏ** (nước `look`, không phải vũng trên nền) |
| `rung_nam` | 42, 06, 27 | Đêm xanh thẫm, 12 cụm nấm lân quang |
| `thanh_dia` | 40, 10, 03 | Đá sáng, nước ngọc trong; vòm đền, bàn thờ, cột |

**Màu và thời tiết từng khu (24/12/2026):** vừa vào phòng phải nhận ra khu. Nguồn duy nhất là
`themes.json` (`look`, `ground`, `fog_appearance`); sửa xong chạy `scripts/apply_theme_look.py` để
đẩy vào phòng đã dựng (không vẽ lại nền, không đụng quái/gimmick; `--check` để kiểm tra lệch).

| Dạng | Màu đất / không khí | `weather` (`MistyWeather.Kind`) |
| --- | --- | --- |
| `nghia_dia` | Xanh đêm, trăng lạnh | 1 mưa phùn |
| `nha_san` | Xanh thép ướt | 2 mưa to |
| `xom_phai` | Xám nhạt, trời phẳng | 3 tro rơi |
| `cong_vien` | Cỏ xanh tươi, nắng | 4 cánh hoa |
| `ruong_hoang` | Vàng nắng, bóng mây | 5 rơm bay theo gió |
| `le_hoi` | Tím hoàng hôn | 6 đốm lửa đèn |
| `ho_mau` | Đỏ thẫm | 7 than hồng |
| `rung_nam` | Tím chàm, đêm | 8 bào tử sáng |
| `thanh_dia` | Ngọc, nắng vàng | 9 bụi sáng |
| `rung_khong_lo` | Nâu cam mùa thu | 9 bụi nắng + nhiều lá rơi |
| `cho_den` | Tím than, đèn tím và xanh ngọc (07, 09, 23, 38) | 0 (đom đóm và sương do `NightMarketDressing`) |

- 14 phòng đầm lầy và boss không có thời tiết: chúng là nền để các khu nổi lên.
- `dry_ground_tint` nhân ở không gian tuyến tính nên mạnh hơn con số: giữ khoảng 0,6–1,6. Hồ máu
  không được đỏ hơn vòng cảnh báo.

- Vũng trên ảnh nền vẫn phải theo ràng buộc shader `min(g, b) − r ≥ 0,024`: Hồ máu chỉ đỏ ở nước
  bao quanh và grade. Nước đỏ trong đảo cần khoét `cuts` (nước sâu dùng shader nước đầm).
- Builder chỉ biết các món có trong `CITY_PROPS`; biến thể `_b` (ảnh thay thế) chưa nối vào.
- Khu nào cũng mới chỉ khác bằng màu, ánh sáng, mật độ cây và đồ thành phố có sẵn. Prop riêng
  (bia mộ thủy thủ, bù nhìn, cây khổng lồ, nấm khổng lồ, tượng đền, bộ đồ xám) vẫn cần ảnh mới.
- Gimmick riêng từng khu chưa làm.

### Quy tắc giữ chất Misty

- **Giữ chung mọi phòng:** họ màu rêu–ô-liu–bùn (mục 4), nước đầm bao quanh đảo, sương và gió
  lá, có tràm hoặc đước ở rìa, lửa trại ấm nổi trên nền lạnh, đọc được trong sương.
- **Chỉ đổi 5 yếu tố:** (1) màu nền chủ đạo, (2) tỉ lệ nước, (3) hình dáng thực vật, (4) một màu
  nhấn ánh sáng, (5) một dấu mốc riêng. Mỗi dạng chỉ lệch một chút khỏi Đảo Đầm; đừng đổi hẳn
  bảng màu hay bỏ nước bao quanh.
- **Độ sâu tăng từ đông sang tây** theo flow GDD (*Entrance → Fog → Mud → Ambush → Checkpoint →
  Dense Swamp → Boss*): đông sáng và dễ đọc, tây tối, sương đặc, cổ xưa hơn.
- **Hình dạng phòng đổi được bằng nước sâu** (người dùng 13/12/2026: "không nhất thiết theo base
  scene, đa dạng cấu trúc như Coral"). Cửa và sàn va chạm vẫn lấy từ 4 base, nhưng layout khoét
  kênh, vịnh, hồ, đảo nhỏ (mục "Dáng phòng và nước sâu" dưới đây). Chỉ khoét, không nới đất ra
  ngoài base: tường biên của base vẫn nằm ở mép đảo gốc.
- Không thêm tiểu sử hay lore mới qua prop. Dạng nào bám lore thì ghi rõ nguồn; phần suy ra
  phải được người phụ trách lore duyệt.

### Tám dạng và phòng thuộc về

| Dạng | Phòng | Khác gì | Độ lệch / asset |
| --- | --- | --- | --- |
| **Đảo Đầm** (nền chuẩn, như room_00) | 00, 01, 04, 06, 07, 23, 30, 31, 37 | Đảo rêu giữa đầm, rừng tràm. Mỗi phòng một dấu mốc: 04 vườn đước gỗ; 06 lều Ếch Phù Thủy, 07 lều Người Hái Thuốc; 01 trại đước già; 37 và 23 một cổ thụ lớn | Nhẹ. Lều và cổ thụ cần ảnh mới |
| **Bãi Lau Ngập** (đông nam) | 11, 24, 32, 34, 41, 42 | Nước nông phủ rộng, lau sậy cao thay tràm làm tường, ánh vàng nhạt, ít cây to. Sậy phá được, rơi Misty Swamp Weed | Nhẹ. Đã có sậy và nước nông |
| **Bãi Bùn Nâu** | 12, 16, 21, 26, 29, 33 | Nền nâu ướt, mảng đất khô trên bùn, trời thoáng, ít cây. `MudZone` tự vẽ bùn; nền chỉ vẽ đất ẩm nâu. 21 thêm gốc cây rỗng khổng lồ | Nhẹ. Đổi palette |
| **Rừng Rễ Đước** (tây) | 02, 13, 14, 15, 17, 18 | Rễ đước cao chằng chịt làm tường, đường hẹp là cầu rễ hoặc cầu gỗ, nước và bùn sâu hai bên, tối hơn. 15 là nhánh nhỏ gần Secret 08 | Vừa. Có đước, avicennia, sonneratia, lumnitzera; cần rễ cao dạng chắn |
| **Vườn Nấm Độc** (giữa) | 19, 20, 22, 25, 36 | Nấm khổng lồ phát sáng nhạt, nước xanh độc, bào tử bay, nhấn lục–tím. Khớp quái Nấm và Túi Bào Tử | Rõ. Cần nấm khổng lồ và hiệu ứng bào tử |
| **Hốc Phát Sáng** | 08, 09, 10, 35 | Hốc kín dưới vòm rễ, tối, đom đóm dày. Cả 3 Secret cùng dạng để người chơi học "hốc phát sáng = kho báu"; 35 là bản nhẹ báo trước | Rõ. Tái dùng đom đóm; cần vòm rễ |
| **Bến Bỏ Hoang** (tây) | 28, 39, 44 | Dấu vết thủy thủ bị bỏ lại: tàu mắc cạn, neo, cọc, lồng đèn vỡ, hài cốt. Bám lore thủy thủ bị bỏ lại trong sương và quái Hài cốt Sương Mù | Rõ. Cần bộ prop mới |
| **Rêu Cổ & Tâm Đầm** | 27, 38, 43 (rêu cổ); 03, 05, 40 (tâm đầm) | Rêu cổ: cột và phiến đá phủ rêu. Tâm đầm: nước tù, dây leo phủ dày, tối, sương đặc, tăng dần tới boss. **Chỉ** tăng dây leo và độc; không thêm đồ vật hay chi tiết về Seraphina khi chưa được duyệt | Rõ. Cần đá cổ và dây leo |

Tổng 45 phòng: 9 + 6 + 6 + 6 + 5 + 4 + 3 + 6. Thứ tự làm đề xuất: Hốc Phát Sáng, Bến Bỏ Hoang,
Vườn Nấm Độc, Bãi Lau Ngập trước (dễ nhận ra nhất); các dạng nhẹ sau.

### Dáng phòng và nước sâu

Builder khoét nước sâu vào đảo theo layout, ghi footprint riêng của phòng
(`ground/rooms/misty_swamp_room_XX_footprint.png`, gắn vào material) và sinh nhóm `DeepWater`:
cọc trụ vô hình (r 0,45 m, cách ≤ 0,55 m) ở lớp biên người chơi + biên quái (256 | 512), dọc mép
nước. Foxy và quái dừng ở bờ; đòn bắn bay qua. Bờ, viền mực, bóng nước và nước đầm tự theo
footprint mới. Khóa layout:

| Khóa | Nghĩa |
| --- | --- |
| `cuts` | Danh sách vùng nước: `{"line": [[x, z], ...], "width": m}` kênh theo đường gấp khúc; `{"ellipse": [x, z, rx, rz]}` hồ/vịnh; `{"polygon": [[x, z], ...]}` khoét tự do (lõm được) cho dáng chữ L, mũi nhọn, vịnh. `wobble` (m) làm bờ uốn |
| `islets` | `[x, z, rx, rz]` trả đất lại giữa vùng khoét. Tự thành `keep_clear`: không cây, vũng, tàn tích trên đảo nhỏ, chừa chỗ cho hố, trụ, rương |
| `bridges` | `[x, z, yaw, dài, rộng]` khe không có cọc cho `MistyRaisingBridge`; tự `keep_clear` hai đầu cầu |
| `trail_via` | `{"<thứ tự cửa>": [[x, z], ...]}` điểm đường mòn đi qua để vòng quanh nước (thứ tự cửa theo probe) |
| `city.fight_clearance` | Tàn tích cách vị trí quái ≥ giá trị này + bán kính prop (mặc định 4,5 m) để còn chỗ né |

Quy tắc khi khoét:
- Mỗi cửa mở phải còn đường đất tới tâm, hoặc qua hố/cầu. Thử bằng `scripts/godot/test_water_mech.gd` và `test_water_mech2.gd` (đi
  vào bờ, chui hố, nâng cầu) trước khi báo xong.
- Nội dung (quái, trụ, harvestable, rương) cách bờ nước ≥ 2,5 m. Probe lại khi dời nội dung.
- Kênh rộng ≥ 4,4 m để đòn cận chiến không với qua; trụ cần bắn qua đặt cách bờ bên kia ~7 m.
- Không để dải đất mảnh < 3 m ở mép (trông như lỗi và Foxy kẹt): cho vùng khoét lấn ra ngoài
  đảo gốc thay vì dừng sát mép.
- Mẫu: 16 (hai kênh, hai cặp hố, hai cầu), 23 (vịnh + đảo, hố bị thùng che), 28 (kênh chéo +
  cầu), 43 (hồ chữ L + đảo), 38 (chữ S với `trail_via`), 22/32/35/36/39/41/44 (chỉ đổi dáng).

### Biến thể "Đầm Cỏ Ngập" (phòng phần lớn là nước)

Dùng khi người dùng muốn một phòng nước chiếm phần lớn, cỏ mọc dưới nước. Hợp phòng trung gian
hoặc phòng bí mật có rương, ít quái, để đổi nhịp giữa các phòng đánh nhau. Đã dùng ở room_42
(trung gian, 55% nước) và room_24 (Raid, 26% nước vì có sân trụ và bốn mảng bùn). Layout của hai
phòng đó là mẫu thật; ưu tiên chép từ đó.

Layout (theme `bai_lau`), các khóa cần đổi:

```json
"theme": "bai_lau",
"flood": true,
"ponds": [],
"path_half_width": 1.1,
"hub_radius": 3.5,
"clearings": [[0, 0, 3.5], [-9, -8, 2.5], [9, 7, 2.5]],
"forest": {"count": 20, "in_water_share": 0.0, "south_path_clearance": 7.0},
"plants": {"lily_pond": 45, "duckweed_pond": 40, "reeds": 85,
  "reed_spacing": 1.25, "reed_water_depth": 3.0, "stumps": 3, "lotus": [[8, -9], [-8, 9]]}
```

- `flood` làm ngập cả đảo, chỉ chừa viền bờ, đường mòn, `clearings`, `keep_clear` và bùn; mép
  tự uốn lượn. `clearings` đặt xa đường mòn thành **gò đất**; đặt rương hoặc nội dung lên đó.
  Khai `clearings` thì phải tự khai cả sân giữa (`hub`).
- **Không để tràm đứng trong nước** (`in_water_share` 0): tán cây ở nửa nam che mất Foxy. Cây
  khung nằm ở `backdrop` ngoài đảo.
- Giữ đường khô nối mọi cửa. Đừng ép trên khoảng 65% nước: mất đường đọc và hết chỗ đứng.
- Lau cao chỉ mọc quanh bờ (`reed_water_depth` là khoảng cách xa nhất từ bờ), giữa mặt nước chỉ
  có bèo và lá sen, để Foxy và đòn báo trước của quái không bị che. Không thêm `DenseFogZone`.
- Nước nông chỉ phát tiếng và gợn sóng, không làm chậm.
- Quái và gimmick phải đứng trên đất khô theo `placement.md`. Raid cần sân 6–7 m.
- Lau chém được và rơi Misty Swamp Weed: 60–70 cụm là nhiều tài nguyên hơn phòng thường, báo người
  dùng để cân lại kinh tế.
- Nhiều cây nổi và lau hơn hẳn: đo hiệu năng cạnh phòng cũ (mục 7).

### Asset còn thiếu cho các dạng

Đã có: sậy, đước (mangrove, avicennia, sonneratia, lumnitzera), tràm 5 biến thể, đom đóm, Đèn Soi
Sương, Hạt Soi Sáng, Túi Bào Tử, cầu gỗ, lá sen/bèo/sen. Chưa có: nấm khổng lồ phát sáng, tàu
mắc cạn/neo/cọc/lồng đèn/hài cốt, đá và cột cổ phủ rêu, vòm rễ và rễ cao chắn đường, dây leo
phủ, gốc cây rỗng khổng lồ, lều thầy thuốc. Ảnh mới đi theo quy trình tối ưu của `AGENTS.md`
(512 px cho prop nhỏ, giữ alpha, báo dung lượng) và quy tắc prop ở mục 5.

### Cách áp một dạng cho một phòng (đã chạy cho 16 phòng, xem danh sách trên)

Phòng **không** cần sửa tay `.tscn` nữa: script đọc phòng hiện có và giữ nguyên mọi thứ không
phải cảnh trí.

1. Chọn dạng theo bảng; đọc vai trò phòng, giữ nội dung và cửa.
2. Chụp dữ liệu phòng cũ bằng probe (không cần cửa sổ):
   `godot --headless --path . --script res://.claude/skills/misty-swamp-room-art/scripts/godot/probe_misty_room.gd -- res://world/biomes/misty_swamp/map/room_XX.tscn`
   rồi lấy dòng `PROBE_JSON {...}` lưu vào `scripts/layouts/probe/room_XX.json`. Probe in ánh
   xạ ảnh nền đo từ `global_transform`, cửa mở + độ cao cầu gỗ, vòng bùn, và vị trí mọi node
   không phải cảnh trí (quái, trụ, harvestable, hoa).
3. Chép `layouts/room_30.json` (Large) hoặc `room_09.json` (Medium) hoặc `room_29.json`
   (ngang). Khóa mới so với room_00: `base` (`large`/`medium`/`horizontal`), `theme`
   (`dao_dam`, `bai_lau`, `bai_bun`, `hoc_sang`, `vuon_nam`), `probe`, `material`. Đường mòn và
   cửa **tự sinh** từ cửa mở tới giữa phòng (`hub`, mặc định 0,0); vũng, cây, sậy tự tránh
   `keep_clear` suy từ probe (harvestable 2,2 m, quái 2 m, trụ 2,5 m, còn lại 1,8 m) và vòng
   bùn. Chỉ cần viết `seed`, `ponds`, `fireflies`, và khóa `forest`/`backdrop`/`plants` nếu
   muốn lệch khỏi mặc định của dạng. Khóa thêm hay dùng:
   - `hub` `[x, z]`: nơi các đường mòn gặp nhau; đặt ở nội dung chính (lửa trại, trụ, sân đánh).
   - `keep_clear`: điểm probe không thấy (Marker3D `RoomReward` của rương, cửa bí mật đang ẩn của
     `ExitSeal`: rải một chuỗi vòng từ cửa vào trong để không cây/vũng nào chắn lối khi cửa mở).
   - `clearings` `[[x, z, r]]`: phòng Raid cần sân trống 6–7 m ở giữa, nếu không tràm cao mọc
     ngay nam tâm phòng che Foxy giữa trận (room_24 lần đầu).
   - `pond_items`: đường dẫn node mà layout muốn đứng trong nước nông (Bông Bật Gió "dưới nước"
     ở room_21). Vũng ôm điểm đó được phép chạm mép bùn; probe không giữ chỗ cho nó.
   Probe bỏ qua `Accents`, `LootTrailPool`, `GoldPickupPool`; cổng `RaidGate*` giữ chỗ 2,8 m.
   Phòng bùn phủ nhiều (21: 80%, 24: 35%) gần như không còn chỗ cho vũng theo luật cách bùn;
   builder in "dropped" thì dời vũng sang dải đất trống, đừng nới luật cho mọi vũng.
4. Dạng nằm ở `scripts/themes.json`: bảng màu nền, thông số `MistyRoomLook` (môi trường, nắng,
   nước, grade, gió lá), tỉ lệ biến thể tràm, màu đom đóm, mặc định `forest`/`backdrop`/
   `plants`. Đom đóm dạng `[x, z, "spore"]` dùng màu `spore_glow` (Vườn Nấm Độc: bào tử tím
   lục quanh Túi Bào Tử).
5. Chạy script (mục 4), import, chụp ảnh (mục 6), đo hiệu năng cạnh phòng cũ (mục 7).
   Script tự: ghi `.tres` nền riêng của phòng, đổi `material_override`, hạ cầu gỗ cửa mở xuống
   dưới mặt đất, ghi node `MistyRoomLook` (+ `SwampFog` nếu phòng chưa có `AmbientFog`), thay
   cây/nước/lá/sậy. Mọi phòng dùng chung `misty_room_look.gd`, nên phòng mới **không** chép
   khối môi trường/nước/grade vào `.tscn` như room_00 (room_00 vẫn giữ bản cũ, cùng giao
   diện).
6. Đo hiệu năng so với phòng cũ **ngay trong một lượt chạy**; nếu GPU hoặc số draw cao hơn,
   giảm `forest.count`, `backdrop.count`, `plants.*`, `fireflies` cho tới khi bằng phòng cũ.
   Kết quả lần áp đầu: 29/11/24/19 thấp hơn phòng cũ (GPU 4,8–5,6 ms so với 5,9–6,4); 30 và 09
   phải cắt bớt cây, lá, đom đóm mới bằng phòng cũ.

## Quy trình

`godot` là bản console Godot 4.7.2 (máy hiện tại:
`C:/Users/dfgd/Downloads/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe`).
Máy không có Python cài sẵn: chạy script bằng `uv run --with numpy --with pillow python <script>`.

### 1. Khảo sát phòng

1. Mở scene: loại base (Large, Medium, dọc, ngang), `open_exits`, đích cửa, nội dung đang có
   (công trình, rương, trụ, Raid, bùn, sương, harvestables).
2. Đọc dòng của phòng trong `misty_swamp_layout.md` và vị trí phòng trong
   `misty_swamp_layout.svg`. Ghi lại nội dung phải giữ. Chạy
   `python .claude/skills/misty-swamp-room-art/scripts/check_connections.py <số phòng>`: cửa
   phải khớp bảng layout, hai chiều và khớp bản đồ thế giới trước khi vẽ đường tới cửa.
3. Chép scene gốc vào scratchpad trước khi sửa, để đo hiệu năng trước/sau (mục 7).

### 2. Cấu hình phòng (một lần mỗi phòng, sửa `.tscn` bằng văn bản)

Chép từ room_00, đổi theo vai trò phòng:

| Khối | Ở room_00 | Ghi chú |
| --- | --- | --- |
| `SwampEnvironment` (Environment) → `General/WorldEnvironment` | nền `(0.03, 0.04, 0.03)`, ambient `(0.58, 0.66, 0.58)` × 0,65, Filmic, glow 0,55/0,9 | Glow làm đom đóm và lửa sáng lên |
| `General/DirectionalLight3D` | màu `(0.86, 0.93, 0.86)`, năng lượng 0,78 | Lạnh, yếu hơn Coral |
| `SwampWaterMaterial` (`coral_lagoon.gdshader`) trên `SwampWaterQuad` 400×400 → `General/VoidSmoke` | deep `(0.045, 0.055, 0.035)`, lagoon `(0.17, 0.2, 0.12)`, shallow `(0.21, 0.18, 0.11)`, reef `(0.15, 0.17, 0.1)` phủ 0,45 mạnh 0,35, caustic 0,06, foam `(0.3, 0.32, 0.2)` rộng 0,18, swash 0,12, ring 0,1, `surface_height_meters` 0,294 | `shore_distance`, `shore_rect`, `shore_reach_meters` (16) do script ghi. Nước tối dần từ mép đảo ra xa: đây là **bóng tối quanh phòng**, không tốn thêm gì. Foam sáng/rộng trông như **bãi cát**; reef sáng/đậm trông như **bãi đất** trong nước (lá sen nhìn như nằm trên bờ) — giữ cả hai tối và nhạt |
| `Exits/<Hướng>Path/Boardwalk` (cửa đang mở) | override `transform`, hạ cầu xuống y thế giới **0,27** (base để 0,296, cao hơn mặt đất 2 mm nên cầu vẽ đè lên mép đất). Room_00: Right local y 0,119385, Left 0,162116 | Mép đất phải vẽ đè lên đầu cầu. Collision cầu không đổi. Cách tính: `local_y = (0.27 − y_thế_giới_của_Path) / 2` |
| `RoomAtmosphere` (`world/effects/room_atmosphere.tscn`) | `Vintage`: exposure 0,96, saturation 0,74, tint `(0.9, 1, 0.9)`, vignette 0,32; `WindAndLeaves`: lá 8, vệt gió 5, gió `(40, 12)`, giật 9 | Thêm `[editable path="RoomAtmosphere"]` |
| `AmbientFog` (`world/gimmick/fog/ambient_fog_cloud.tscn`) | `(0, 0, 8)`, `fog_density` 0,5 | Phòng sương dày tăng mật độ theo `fog.md` |
| `Environment/BaseGround/Sprite3D` → `material_override` | `ground/misty_swamp_room_00_ground.tres` | Chép .tres, **bỏ uid**, đổi `surface_texture` sang ảnh của phòng; `water_distortion_uv` 0,0008, `water_sheen_strength` 0,06, `water_motion_enabled` bật |

Dời `Campfire`, `CheckpointWaystone`, harvestables tới vị trí mới nếu cần (giữ tên node và
rotation), rồi khai báo các vị trí đó trong layout (`clearings`, `keep_clear`).

### 3. Layout JSON

Chép `scripts/layouts/room_00.json` thành `room_XX.json`. Các khóa (mét thế giới, x đông, z nam):

| Khóa | Nghĩa |
| --- | --- |
| `scene`, `footprint` | Scene phòng; ảnh footprint của base (Large: `coral_valley_ground.png`, alpha = đất) |
| `out_ground`, `out_shore` | `assets/sprites/biomes/misty_swamp/ground/rooms/misty_swamp_room_XX_{ground,shore}.png` |
| `seed` | **Khác nhau mỗi phòng** |
| `scatter_bounds` | `[x_min, z_min, x_max, z_max]` vùng được rải cây nền/lá ngoài đảo |
| `exits` | Điểm mép đất của từng cửa **mở**; cây và lá tránh quanh đó |
| `paths`, `path_half_width` | Bézier 4 điểm từ cửa vào giữa; đường đất nén. Đường phải liên tục và không cắt vũng |
| `clearings` | `[x, z, bán kính]` sân đất nén (lửa trại, waystone, sân trụ/Raid) |
| `keep_clear` | `[x, z, bán kính]` chỗ có công trình/harvestable; cây tránh thêm `keep_clear_clearance` |
| `ponds` | `[x, z, bán_trục_x, bán_trục_z, góc]` vũng; mép tự méo. Script **tự thu nhỏ (tới 50%) và dời tâm (tới 4 m)** để cả vũng, mép méo và bờ bùn nằm trọn, không chạm đường, sân, `keep_clear` hay mép đảo; in ra vũng đã chỉnh, khi đó **chép giá trị mới vào layout**. Vũng gần nhau được phép nhập thành hồ nhiều thuỳ. Room_00: hai hồ lớn bắc/nam + 5 vũng nhỏ ≈ 14% đất |
| `forest` | `count`; `spacing_open`/`spacing_dense` (thưa gần đường, dày ở rìa); `path_clearance`, `south_path_clearance`, `clearing_clearance`, `keep_clear_clearance`; `edge_clearance` (2,2 m: gốc cách mép đảo); `in_water_share` (tỉ lệ nhận cây đứng hẳn trong vũng) |
| `backdrop` | Cây nền ngoài nước: `count`, cách mép đảo `min_out`–`max_out`, bỏ phía nam `z > skip_south_z` (che camera), `spacing` |
| `plants` | `lily_lagoon`, `lily_pond`, `duckweed_lagoon`, `duckweed_pond`, `lotus` (điểm cố định, 1–3 bông ở dấu ấn), `reeds`, `stumps` |
| `flood` | `true`: ngập cả đảo, chỉ chừa lối và sân (biến thể Đầm Cỏ Ngập). Thêm `plants.reed_spacing` (mặc định 2,4) và `plants.reed_water_depth` (mặc định 1,3) |
| `fireflies` | `[x, z]` các đám đom đóm, ở chỗ tối: bìa rừng, bờ vũng, cạnh cửa; không đặt trên đường chính |

### 4. Chạy script

```bash
python .claude/skills/misty-swamp-room-art/scripts/build_swamp_room.py .claude/skills/misty-swamp-room-art/scripts/layouts/room_XX.json --preview
```

Script (cần `numpy`, `Pillow`):

- vẽ ảnh nền 1254² RGB theo bảng màu dưới, có viền mực quanh vũng, bờ bùn sẫm ở mép đảo, đường
  đất nén, chồi cỏ/sỏi/lá/cành phẳng thưa, dồn ra rìa;
- bake `shore` 512² (khoảng cách tới đảo) cho nước đầm và ghi `shore_rect` vào material;
- ghi `water_cell_runs` của `ShallowWater` theo đúng vũng vẽ;
- xóa và sinh lại năm nhóm node `Forest`, `Backdrop`, `WaterPlants`, `SwampProps`, `Fireflies`,
  thêm `ext_resource` còn thiếu, xóa `ext_resource` không còn ai dùng. Mọi node khác giữ nguyên;
- `--preview` lưu `output/misty_swamp_room_art/<ground>_preview.png` (vòng vàng = cây, chấm xanh
  = cây trên nước). Ảnh này **không** đưa vào thư mục asset.

Ánh xạ ảnh nền theo base (đo từ `global_transform` của `Environment/BaseGround/Sprite3D`
khi scene đã chạy; `probe_misty_room.gd` in lại cho từng phòng, script thoát nếu lệch):

| Base | m/px X | m/px Z | Tâm (x, z) | Mặt sàn y |
| --- | --- | --- | --- | --- |
| `large` | 0,03484093 | 0,04428137 | (0,122024; 2,095382) | 0,294 |
| `medium` | 0,02986365 | 0,03795546 | (0,104592; 1,780884) | 0,252 |
| `horizontal` | 0,04479547 | 0,0284666 | (0,149388; 2,445104) | 0,252 |
| `vertical` | 0,02239774 | 0,05693319 | (0,149388; 2,445104) | 0,252 |

Khoảng cách vũng tính theo
**mét** (không theo pixel), vì ảnh footprint bị kéo khác nhau mỗi base (ngang: 1,57 lần). Kiểm nhanh: lửa trại đặt ở toạ
độ của `clearings` phải nằm đúng giữa sân đất nén trong ảnh chụp.

Quy tắc đặt của script (đừng nới khi chỉnh):

- **Vũng trọn vẹn:** xem khóa `ponds`.
- **Lá nổi trọn trên nước:** mỗi lá/thảm bèo tính bán kính thật từ `region_rect` × pixel size ×
  scale; ngoài đảo phải cách mép đất ≥ bán kính + 0,6 m, trong vũng phải cách bờ ≥ bán kính +
  0,3 m. Sen ở `lotus` không đạt điều kiện thì bị bỏ và in cảnh báo.
- **Gốc cây trọn một bên:** cây trên đất cách mép đảo ≥ `edge_clearance` và cách bờ vũng ≥ 1,2 m;
  cây trong nước phải vào sâu ≥ 1 m. Sậy: trên đất sát bờ (0,5–1,1 m), sát mép đảo, hoặc đứng
  trong vũng 0,4–1,3 m từ bờ; không bao giờ đặt ngoài đảo (Foxy phải chặt được).
- Script ghi `water_contact` cho từng prop: `2` (WET) nếu đứng trong vũng, `3` (MUD) nếu cây đứng sâu trong
  vùng bùn (khóa `forest.mud_share`; không đặt cây sát mép bùn), `1` (DRY) nếu không. WET/MUD làm gốc
  cây ngả màu nước/bùn và chìm nhẹ; `AUTO` tự nhận cả vũng lẫn `MudZone` lúc chạy.

**Cách vẽ nền (bản 12/2026, sau khi người dùng chê nền "chắp vá nhiều mảng màu"):**

- **Một tông, chuyển mềm.** Nền là rêu xanh xám, chỉ trôi nhẹ sang sáng/tối bằng nhiễu mềm,
  **không dùng ngưỡng cứng** (smoothstep hẹp) để cắt mảng màu. Mảng đất trần, cụm rêu tối có
  viền rõ trông như vá áo: đừng thêm lại.
- **Chất liệu bằng nét cọ**, không bằng màu: `brush_grain` vẽ hàng nghìn nét ngắn làm sáng/tối
  nhẹ phần bên dưới.
- **Mép đảo sẫm và ướt dần**, bóng mềm dưới mỗi gốc cây.
- **Đường mòn là đất mòn**, sáng hơn rêu một bậc, rêu lấn vào từng đốm, mép mềm. Phải đọc được
  trong sương nhưng không giống đường lát (đã thử sáng hơn: trông như xi măng).
- **Vũng méo tự nhiên** (thuỳ theo sin, `POND_LOBE_MIN`), nước xanh đen, viền mực, vành sáng mờ.
- Đổi màu theo dạng chỉ là **lệch nhẹ** trong `themes.json`; mọi dạng chung một họ màu lạnh.

**Không khí theo concept (u tối, sương, không an toàn):** nền trời và nước xa cùng màu sương
`(0.3, 0.41, 0.41)` để rìa phòng tan vào sương thay vì đen kịt; nắng lạnh yếu; bão hoà 0,84;
sương `fog` 0,22–0,34 (phòng sương dày theo `fog.md` thì tăng); 6 vệt sương trôi; cây nền nhạt
dần vào màu sương (`BACKDROP_MIST`). **Đã thử và bỏ:** nắng vàng ấm, nước xanh ngọc, bão hoà
1,08 — sáng đẹp nhưng ra rừng nhiệt đới, mất chất đầm sương.

**Điểm sáng nhấn:** cụm nấm phát sáng `swamp_glow_mushrooms.tscn` (atlas
`props/misty_swamp_glow/`, 3 dáng × 2 màu: xanh lục lam, hổ phách), 2–8 cụm/phòng qua khóa
`accents` (`colour`, `count`, `lotus`), kèm quầng sáng vẽ mềm trên nền. **Không** tô nấm màu
tím: trùng quái Nấm. Sen hồng thêm 1–3 bông trong vũng.

**Bùn (`MudZone`):** đất ướt xanh ô-liu sẫm, cùng họ màu với nền, mép mềm (`edge_softness` 0,6),
**không viền mực** (viền làm bùn trông như dán lên nền). Script vẽ nền làm đất quanh vòng bùn
sẫm và ướt dần để mép bùn chìm vào đất. Khi đặt `extra_circles`, **đừng cho nhiều vòng cùng chạm
một đường** (room_29 cũ: mọi vòng chạm x = 5,75 nên mép bùn thẳng tắp); cho tầm với lệch nhau
vài mét. Cụm vòng chồng nhiều từng phình vô hạn qua smin; giờ shader và `contains_world_point`
cùng giới hạn phình ở `k/4`.

Màu nền chuẩn nằm ở `PALETTE` trong `build_swamp_room.py`. Ràng buộc shader: nước phải có
`min(g, b) − r ≥ 0,024`, đất phải có `r ≥ min(g, b)` gần đúng; đổi màu thì kiểm lại.

### 5. Bộ prop (đều trong `world/biomes/misty_swamp/objects/` trừ khi ghi khác)

| Prop | Scene | Đặc điểm |
| --- | --- | --- |
| Tràm 01–05 | `melaleuca_tree.tscn`, `melaleuca_tree_02..05.tscn` | 02–05 kế thừa 01 (thân có collision, không phá được, gió, bóng đất). Scale trong script cho cây ~5–6,5 m; 04 là cây thấp tán rộng, dùng sát nam đường |
| Cây nền | `misty_backdrop_tree_01..05.tscn` | Sprite3D billboard dùng chung `destructible_wind.gdshader` (gió 0) để gốc chìm trong nước đầm; không script, vật lý, bóng. Script đặt `modulate` tối dần theo khoảng cách tới đảo (1 → 0,5 sau 9 m) |
| Lau sậy | `swamp_reeds.tscn` | Lắc gió, đi xuyên được; **phá được như dương xỉ** (3 HP, 25% rơi `misty_swamp_weed` — Misty Swamp Weed); ở bờ vũng, trong vũng nông, mép đảo |
| Gốc mục | `swamp_rotten_stump.tscn` | Chặn (trụ r 0,55), có bóng; trong rừng |
| Lá sen / bèo / sen hồng | `swamp_lily_pad.tscn`, `swamp_duckweed.tscn`, `swamp_lotus.tscn` | Sprite3D nằm ngang, `region_rect` cắt từ atlas 512² (rect trong script), không collision, không bóng; y = 0,31 |
| Đom đóm | `world/biomes/misty_swamp/effects/firefly_swarm.tscn` | 12 con / đám, một MultiMesh; tụ quanh điểm, **tản ra khi Foxy vào trong 3,4 m**, tụ lại khi Foxy đi |
| Đước gỗ (thu hoạch) | `sonneratia_tree.tscn` | Đặt tay trong `Harvestables` |

**Gốc hoà vào nước (mọi `DestructibleProp` có `swingable`):** nhóm export *Water*:
`water_contact` (AUTO: tự hỏi `ShallowWaterRegion` gốc có nằm trong ô nước không; DRY; WET) và
`water_depth_meters` (0,45). Khi ướt, phần thân dưới mặt nước lấy màu nước, nửa dưới mờ dần
rồi biến mất, có vệt sáng mảnh ở mặt nước. Hiệu ứng nằm trong `destructible_wind.gdshaderinc`
dưới dạng uniform `water_line`/`water_root_line` (0 = khô): **không thêm shader hay biến thể
mới**, prop khô không đổi gì. Prop đặt tay (harvestable) để AUTO là đủ.

Ảnh nguồn của prop mới: `assets/sprites/biomes/misty_swamp/props/misty_swamp_*.png` (512 px,
cây tràm 768×1152). Ảnh gốc độ phân giải lớn nằm ở `output/imagegen/`.

### 6. Xem lại bằng mắt

```bash
godot --headless --path . --import
godot --path . --resolution 1280x720 --script .claude/skills/coral-valley-room-art/scripts/godot/screenshot.gd -- res://world/biomes/misty_swamp/map/room_XX.tscn out.png 3 <x> <z>
OVERVIEW=72 godot ... screenshot.gd -- <scene> over.png 3
```

Chụp: cạnh lửa trại/giữa phòng, từng cửa mở, cạnh vũng lớn, mép nam đảo, toàn cảnh. Kiểm:

- Foxy, lửa trại, waystone, đường **không bị tán cây che**; nếu che, tăng `south_path_clearance`
  hoặc `keep_clear_clearance`, giảm scale trong `TREE_VARIANTS`.
- Nước quanh đảo đọc ra là **nước bùn**, không phải khói đen hay bãi cát (soi màu pixel ở mép đảo
  nếu nghi ngờ: dải sáng ngay ngoài viền mực là foam).
- Không có cây/lá đè lên đường, cửa, vũng giữa đường; lá sen nằm trên nước.
- Đom đóm: chụp Foxy ở xa (~5 m) rồi đứng cạnh một đám; đám phải tản ra.
- Có thể dùng `show_player_state` của `ShallowWater` để kiểm ranh giới nước.

### 7. Hiệu năng (quan trọng nhất)

Mốc room_00 (Large, AMD 780M, Compatibility, so với bản room_00 trước khi dựng lại, cùng lượt):
GPU 6,5–6,6 ms so với 6,6 (lửa trại), 6,3–6,8 so với 7,0 (nam), 5,4–5,8 so với 4,8–5,4 (cửa
đông); render-cpu +0,3–0,5 ms; ~165–205 draw call so với 150–168; 1% low < 15 ms. Gốc hoà
nước, cây nền tối dần và nước tối dần không làm đổi số này.

Ngân sách mỗi phòng Large (vượt thì đo lại và cắt):

| Thứ | Tối đa | Vì sao |
| --- | --- | --- |
| Tràm `Forest` | ~45 | Có collision, gió, bóng đất: đắt nhất |
| Cây nền `Backdrop` | ~30 | Rẻ (không script/bóng) nhưng mỗi cây một draw call |
| Lá nổi `WaterPlants` | ~50 | Mỗi lá một draw call |
| Lau sậy + gốc | ~20 | Lau có gió |
| Đám đom đóm | 5 × 12 con | Một draw/đám; chỉ chạy `_process` khi trên màn hình |

Quy tắc:

- Không thêm shader mới; dùng lại `coral_lagoon`, `vintage_overlay`, `misty_swamp_ground`.
- Prop trang trí không script, không collision, không bóng trừ khi cần (cây nền, lá nổi).
- Đom đóm đã tắt `physics_interpolation_mode` (cập nhật trong `_process`); giữ vậy nếu chép.
- Đo: chép bản trước khi sửa vào `world/.../map/zz_perf_old_room_XX.tscn` tạm thời, chạy
  ```bash
  godot --path . --resolution 1280x720 --script .claude/skills/coral-valley-room-art/scripts/godot/measure_gpu.gd -- <x> <z> <cũ> <mới> <cũ> <mới>
  ```
  ở 2–3 vị trí, **khi máy rảnh** (đừng chạy lint/import song song). iGPU nóng lên làm số trôi
  2–3 lần; chỉ tin lượt mà bản cũ cho số ổn định. Xóa bản tạm sau khi đo.

### 8. Kiểm tra khác

- `check_connections.py`: cửa khớp layout, hai chiều, khớp `world_map.tres`
  (`references/connections.md`).
- `check_exits.gd` (Coral) dùng được cho Misty. Khi máy chậm, nó báo FAIL lệch một nhịp (cửa
  đầu "loaded" chính phòng, cửa sau "loaded" đích của cửa trước): chạy lại với
  `TRANSITION_SECONDS` lớn hơn (bản tạm, 10 s) trước khi kết luận.
- `probe_room.gd`, `check_props.gd`, `check_enemies.gd` của Coral **không** dùng cho Misty
  (hard-code đường dẫn và luật Coral).
- Phòng có lửa trại hoặc rương: chạy `./test/run_save_load_tests.ps1 -Godot <đường dẫn>`.
- Lỗi `Unrecognized UID "uid://v02r6563vw6l"` khi import đến từ `default_bus_layout.tres`, có
  sẵn trước; không phải lỗi của phòng.
- Godot import có thể tự sửa `.import` của asset dùng chung. Trả lại những thay đổi ngoài phạm vi.

### 9. Import, dọn dẹp, báo cáo

- `.import` của ảnh nền và shore: `compress/mode=1` (Lossy), `lossy_quality=0.85`, mipmaps bật,
  `detect_3d/compress_to=0` như Coral.
- Xóa material/ảnh ground cũ của phòng nếu không còn phòng nào dùng (grep `.tscn`/`.tres`
  trước). Bộ `wetland_set` cũ đã xóa (14/12/2026); không dùng lại.
- Cập nhật mục phòng trong AD và `misty_swamp_ground_assignments.md` khi phòng đổi sang nền mới.
- Báo: lựa chọn (dấu ấn, vị trí đường/vũng/công trình đã dời và lý do), file tạo/sửa/xóa, kích
  thước và dung lượng ảnh, ảnh chụp đã xem, số đo GPU trước/sau, phần chưa kiểm.

## Việc còn thiếu

1. **Nội dung chưa chốt:** lều của 06, cơ chế Quiz của 16.
2. **Phiên bản Misty của `probe_room`/`check_props`:** kiểm collision tràm, khoảng cách tài
   nguyên ≥ 3 m, ngân sách prop tự động.
3. **Đặt quái Misty:** `references/placement.md` mượn khoảng cách của Coral, chờ người dùng duyệt;
   chưa có script kiểm đợt quái của Trụ Hộ Mệnh.
4. **Asset riêng cho Rừng Rễ Đước, Bến Bỏ Hoang, Tâm Đầm**: các phòng này đã có ground mới
   nhưng đang mượn dạng gần nhất.
5. **Asset cho dạng khác lạ:** Hốc Phát Sáng (09) và Vườn Nấm Độc (19) hiện chỉ khác nhờ màu,
   đom đóm và bào tử; chưa có nấm khổng lồ phát sáng. Bãi Lau Ngập (11, 24) chưa có lau nền
   ngoài nước rẻ (đang dùng sậy chặt được, 34 cái). Cần ảnh mới (xem "Asset còn thiếu").
   `bai_lau` và `bai_bun` mới nghiêng màu, tỉ lệ nước còn khiêm tốn (3–9% đất): muốn "ngập"
   hơn thì tăng `ponds`, nhưng phòng Raid (24) phải để vùng khô cho quái trồi lên.
6. **Duyệt dạng môi trường:** bảng "Dạng môi trường theo vùng" chưa được người dùng duyệt từng
   dạng; cần chốt số dạng và thứ tự làm. Cập nhật AD sau khi duyệt.
7. **AD:** bảng màu và ngôn ngữ ground mới mới chỉ ghi trong skill này và mục room_00 của AD;
   cập nhật đầy đủ AD khi hướng nhìn được duyệt.

## Scripts

| File | Việc |
| --- | --- |
| `scripts/build_swamp_room.py` | Nền, nước đầm (shore), `water_cell_runs`, cây/cây nền/lá nổi/lau/gốc/đom đóm vào scene |
| `scripts/themes.json` | Sáu dạng môi trường (thêm `thanh_pho`): màu nền, thông số `MistyRoomLook`, tỉ lệ cây, đom đóm |
| `docs/art/misty_city_prop_geometry.json` (từ gốc repo) | Số đo chân, mốc chạm đất và collider của 40 ảnh thành phố đã duyệt; không dùng bộ sinh ảnh/scene cũ |
| `scripts/layouts/room_00.json` | Layout mẫu kiểu cũ (Checkpoint Large, tự khai báo đường, môi trường chép vào scene) |
| `scripts/layouts/room_XX.json` (mọi phòng trừ 00) | Layout kiểu mới (theme + probe, khóa `city` từ room 22) |
| `scripts/layouts/probe/room_XX.json` | Kết quả probe của phòng trước khi dựng lại |
| `scripts/godot/probe_misty_room.gd` | In ánh xạ nền, cửa, độ cao cầu, điểm mép đảo của cửa (`shore`), vòng bùn và vị trí nội dung phòng |
| `scripts/check_connections.py` | Kiểm cửa nối: đích tồn tại, hai chiều đúng hướng, khớp bảng layout và `world_map.tres` |
| `scripts/godot/check_misty_placement.gd` | Kiểm vị trí quái và gimmick đặt tay (`references/placement.md`) |
| `scripts/godot/find_enemy_spots.gd` | Tìm chỗ đặt quái hợp lệ (khô, xa cửa/lửa trại/trụ, chừa 4,5 m quanh prop thành phố); thêm `near_x near_z` để dời một con |
| `scripts/godot/misty_bot.gd` + `misty_bot.tscn` | Bot chạy cả 45 phòng qua game thật: đi mọi cửa, dọn quái/Raid/trụ/boss/rương, lưu và tải mỗi vòng; ghi báo cáo JSON. Chạy làm main scene có cửa sổ: `godot --path . res://.claude/skills/misty-swamp-room-art/scripts/godot/misty_bot.tscn -- <số vòng> <report.json>` |
| `scripts/add_district_gimmicks.js` + `district_gimmicks.json` | Ghi gimmick theo khu (`docs/world/misty_district_gimmicks.md`) vào scene: mạch phun/sét (`StormDirector` + profile `misty_*`), cột thu lôi, hoa, đèn, sương. Node tên `District*`, chạy lại không nhân đôi. Sau đó probe và dựng lại phòng: `node <script> [số phòng ...]` |
| `scripts/godot/test_shove_objects.gd`, `test_blood_vents.gd`, `test_rhythm_zones.gd` | Chơi thử gimmick mới trong scene thật: vật đánh trượt (22, 24), đá bịt mạch máu (18), vùng có nhịp (44, 14, 17). In `... RESULT ok/fail` |
| `scripts/godot/test_status_gimmicks.gd`, `test_bounce_mushrooms.gd` | Chơi thử túi bào tử (27), vại màu (20), bù nhìn (19) và nấm bật (42) trong scene thật |
| `scripts/godot/check_enemy_reach.gd` | Cho quái mọi phòng hoạt động, báo quái nào đứng ngoài chỗ Foxy với tới (hồ khoét, mép đảo). `-- [số phòng...]`, mặc định cả 45 phòng, khoảng 35 giây mỗi phòng. `find_enemy_spots.gd` **không biết hồ khoét**: chạy kiểm này sau khi đặt quái |
| `scripts/godot/count_strikes.gd` | Đếm số vòng nổ một phòng gọi khi Foxy đứng yên, để đo nhịp hazard; `raid` tự bắt đầu Raid và hạ quái cho đợt tiến lên: `godot --path . --script <script> -- <scene> [giây] [raid]` |
| `world/biomes/misty_swamp/effects/misty_room_look.gd` | Node `MistyRoomLook`: môi trường, nắng, nước đầm, grade, lá gió từ một chỗ |
| `scripts/apply_theme_look.py` | Đẩy màu, sương, thời tiết từ `themes.json` vào phòng đã dựng; `--check` báo phòng lệch |
| `world/biomes/misty_swamp/effects/misty_weather.gd` | Thời tiết theo khu: một bộ hạt đi theo Foxy (mưa: hai), không shader mới; đồ họa thấp giảm nửa số hạt |
| `world/biomes/misty_swamp/effects/swamp_water_noise.tres` | Noise dùng chung cho nước đầm |
| `world/biomes/misty_swamp/effects/firefly_swarm.gd` | Đám đom đóm tản ra khi Foxy tới gần |

Dùng chung từ Coral: `.claude/skills/coral-valley-room-art/scripts/godot/screenshot.gd`,
`check_exits.gd`, `measure_gpu.gd`.
