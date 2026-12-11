# Cửa nối, Raid chặn đá và thông báo vào phòng (Misty Swamp)

Ba việc này sửa trên node gốc của phòng và vài node con. Đọc
`docs/project/conventions.md` trước khi sửa scene hoặc code. Đọc thêm
`docs/systems/raid_room.md` khi làm Raid.

## 1. Cửa nối sang phòng khác

### Nguồn quy tắc

Cửa nào mở và dẫn đi đâu do bảng **"Danh sách phòng và lối nối V2"** trong
`docs/world/misty_swamp_layout.md` quyết định (cột "Lối nối": `Bắc/Đông/Nam/Tây: <số phòng | Hub>`),
cùng với `misty_swamp_layout.svg`. Skill này không tự thêm, bớt hay đổi đích cửa.

Nếu người dùng yêu cầu đổi cửa, sửa đủ năm chỗ trong cùng một lần:
1. Hai scene ở hai đầu cửa.
2. Hai dòng trong bảng.
3. Đường nối trong SVG.
4. `world/world_map/world_map.tres`: mở resource trong editor, chọn canvas bản đồ, bấm
   **Sync rooms from scenes**.
5. Các quy tắc kết nối của tài liệu: phòng chiến đấu không nối thẳng với nhau, và phòng không
   phải cuối nhánh có ít nhất hai cửa.

### Khai báo trong scene

Chỉ sửa **node gốc** của phòng (`BaseRoom`):

| Thuộc tính | Giá trị |
| --- | --- |
| `open_exits` | Cộng cờ: Bắc 1, Đông 2, Nam 4, Tây 8. Ví dụ Bắc + Tây = 9 |
| `<hướng>_destination_scene` | `res://world/biomes/misty_swamp/map/room_XX.tscn` (`up`/`right`/`down`/`left`) |
| `<hướng>_destination_trigger_id` | Để mặc định: tên hướng đối diện (cửa tây tới cửa `right` của phòng kia). Chỉ cửa về Hub ghi `&"gate_swamp"` (room_00) |
| `<hướng>_trigger_id` | Để mặc định |

- Cửa tây của phòng A dẫn sang B thì B phải mở **cửa đông** dẫn về A. Tương tự với Bắc và Nam.
  Hai phòng nằm ở hai ô kề nhau trên bản đồ.
- `BaseRoom._refresh_exits` tự bật/tắt `Exits/<Hướng>Path`, va chạm cầu gỗ và
  `SceneChangeTrigger` theo `open_exits` mỗi lần chạy. Các dòng override con trong `.tscn`
  (`visible = false`, `enabled = false`, `destination_scene` trên trigger) là do editor ghi lại.
  Khi sửa scene bằng văn bản, sửa luôn các dòng đó cho khớp. Cách khác: mở phòng trong editor,
  bấm **Refresh destination exits** rồi lưu.
- Không xóa node `Exits/*Path` của base. Cửa đóng chỉ bị ẩn đi.

### Vị trí cửa theo base (đo bằng `probe_misty_room.gd`, mét thế giới)

`shore` là chỗ cầu gỗ chạm mép va chạm của đảo, tức chỗ Foxy bước lên đất.

| Base | Bắc (z) | Nam (x, z) | Đông (x) | Tây (x) |
| --- | --- | --- | --- | --- |
| Large | −21,3 | (−0,5, 22,3) | 19,2 | −19,1 |
| Medium | −18,2 | (−0,5, 19,1) | 16,4 | −16,4 |
| Ngang (29) | −13,5 | (−0,5, 14,4) | 24,6 | −24,6 |
| Dọc (38) | −27,6 | (−0,5, 28,5) | 12,3 | −12,3 |

Cửa bắc nằm ở x = 0, cửa đông/tây ở z = 0, cửa nam ở x = −0,5. Nếu base thay đổi, chạy lại
probe: trường `shore` có trong mọi mục của `exits`.

### Hình ảnh quanh cửa

- `build_swamp_room.py` tự vẽ đường đất nén từ mỗi cửa mở vào `hub` (mặc định giữa phòng). Nếu
  nội dung chính lệch tâm (lửa trại, trụ, rương), đặt `hub` ở đó để đường dẫn mắt tới mục tiêu.
- Đường đi phải liền một mạch từ cầu gỗ vào trong. Không để vũng, bùn, cây, gốc mục hay
  harvestable chắn ngang. Giữ khoảng trống bán kính ≥ 3 m quanh `shore`: quái và gimmick vẫn
  theo luật M2/G2 trong `placement.md`.
- Hạ cầu gỗ của cửa mở xuống y 0,27 (mục 2 của `SKILL.md`). Script tự làm khi dựng lại phòng.
- Cửa bí mật dùng `ExitSeal` với `hide_path_while_sealed`. Đừng vẽ đường đất dẫn ra cửa đó, vì
  đường đất sẽ làm lộ cửa bí mật.

### Kiểm tra

```bash
python .claude/skills/misty-swamp-room-art/scripts/check_connections.py [số phòng ...]
```

Script đọc văn bản `.tscn`, không cần Godot. Nó báo `FAIL` khi:
- cửa mở mà không có đích, hoặc scene đích không tồn tại;
- trigger đích không có trong phòng kia;
- phòng kia không có cửa dẫn ngược về, hoặc dẫn về qua sai hướng;
- scene lệch với bảng layout;
- scene lệch với bản đồ thế giới. Khi đó bấm **Sync rooms from scenes**.

Không truyền số phòng thì script kiểm cả 45 phòng. Sau đó, nếu cần thấy chuyển cảnh thật, chạy
`check_exits.gd` của Coral (mục 8 của `SKILL.md`).

## 2. Raid chặn đá bị động (kiểu Coral Valley)

Foxy đi vào sâu trong phòng thì cổng đá trồi lên ở mọi cửa, quái trồi từ đất theo đợt. Dọn hết
đợt cuối thì đá chìm xuống, cửa mở và rương rơi xuống. Khác với Raid gọi bằng trụ (26, 27),
kiểu này không cần chém gì để bắt đầu. Hiện chưa phòng Misty nào dùng kiểu bị động: 21, 24, 25
dùng kiểu trụ có cổng đá (mục 2b), số đo cổng ở dưới vẫn áp dụng.

Phòng nào dùng kiểu nào là quyết định của bảng layout (cột Loại và mục "Cơ chế của năm phòng
Raid"). Nếu người dùng muốn đổi một phòng Raid trụ sang Raid bị động, sửa luôn dòng đó trong
tài liệu.

### 2b. Trụ gọi Raid có cổng đá (21, 24, 25)

Vừa vào phòng, mọi cửa trừ cửa Foxy đi qua đã bị đá chặn. Chém trụ thì cửa đó đóng nốt; dọn
xong thì mở hết, và các lần vào sau không chặn nữa.

- `Stage.manual_activation = true`, không có `EntryArea`; trụ là `misty_sync_pillar.tscn` đổi
  script sang `misty_raid_pillar.gd`, gán `stage`.
- Cổng đá đặt như bên dưới và gán đủ vào `Raid/Reward.gates`.
- Thêm `Raid/EntrySeal` (`world/gimmick/raid/raid_entry_seal.gd`): gán `lockdown` và cổng theo
  hướng (`up_gate`, `right_gate`, `down_gate`, `left_gate`). Cửa vào được nhận qua
  `GameManager.arrival_trigger_id`; tải save hoặc hồi sinh thì không chặn trước cửa nào.
- Phòng có `DenseFogZone`: đặt `fog_reveal_radius_meters` cho trụ để người chơi tìm ra.

### Dựng

Làm theo skill `raid-room`: khối ext_resource, `RaidWave`, `RaidSpawnSpec`. Phòng mẫu là
Coral `room_16`/`room_18`. Các điểm riêng của Misty:

1. **Bỏ trụ gọi** (`misty_raid_pillar`) và đặt `Stage.manual_activation = false` (hoặc xóa
   dòng). Gán `activation_area = NodePath("EntryArea")` và thêm `EntryArea` (Area3D,
   `collision_layer = 0`, `collision_mask = 2`, BoxShape3D).
2. **Vùng kích hoạt:** phủ phần đất nơi diễn ra trận đánh. Ở mỗi cửa mở, mép hộp phải lùi
   **khoảng 7 m vào trong tính từ `shore`**. Ví dụ phòng Large có cửa tây và bắc: mép tây
   ≥ −12, mép bắc ≥ −14. Như vậy Foxy vừa bước qua cửa sẽ chưa kích hoạt trận, và
   `check_raid` không báo stage tự bắt đầu khi Foxy xuất hiện ở cửa.
3. **Cổng đá** `world/gimmick/raid/raid_boulder_gate.tscn`: mỗi cửa mở một cái, đặt tên
   `RaidGate<Hướng>` (ví dụ `RaidGateWest`). Đặt ở `shore` lùi **1,7 m** vào trong, `y = 0,1`.
   Khối chặn dày 3,5 m, rộng 9 m, nên phủ hết đầu cầu gỗ:
   - Cửa đông/tây giữ nguyên basis: `Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, x, 0.1, 0)`.
   - Cửa bắc/nam xoay 90°: `Transform3D(0, 0, -1, 0, 1, 0, 1, 0, 0, x, 0.1, z)`.
   - Ví dụ cho Large: tây x −17,4, đông x 17,5, bắc z −19,6, nam (−0,5, 20,6).
   - Gán mọi cổng vào `Lockdown.gates`. Node `RaidLockdown` của Misty đang tên `Raid/Reward`;
     giữ tên đó.
4. **Không vẽ đè lên cổng:** thêm `[x, z, 2.5]` của từng cổng vào `keep_clear` trong layout
   JSON, rồi dựng lại phòng để cây, gốc mục và sậy tránh chỗ đó. Bùn và vũng không được phủ
   chỗ đá trồi lên.
5. **Spawner** vẫn theo luật đất khô: `misty_dry_raid_spawner.gd` gán `mud_zone` và
   `shallow_water` (G5 trong `placement.md`).
6. **Thẻ báo nguy hiểm** (không bắt buộc, giống Coral): đặt `start_title` của Lockdown, hiện
   lúc cửa đóng. Có thể thêm một `Announcement` khi vào phòng với `quiet_after = Raid/Reward`,
   để thẻ thôi hiện sau khi phòng đã dọn (mục 3).
7. Bỏ quái đặt tay trong vùng raid. Quái của phòng chỉ đến từ `RaidWave`. Muốn phòng còn quái
   ở các lần vào sau thì dùng `RaidAftermath`.

### Kiểm tra

- `check_raid.gd` chạy được với Raid bị động và Raid gọi bằng trụ. Nó kiểm cổng trồi và chìm, khóa và mở cửa,
  rương, và stage không tự bắt đầu khi Foxy xuất hiện ở cửa.
- `check_misty_placement.gd` để kiểm quái và gimmick còn lại.
- `check_connections.py` để chắc cửa vẫn đúng.
- Chụp ảnh từng cổng lúc đá đang dựng lên. Cổng đang dùng sprite đá của Coral, nên phải xem nó
  có hợp nền đầm lầy và sương không. Nếu lệch tông, báo người dùng; đừng tự tô lại asset
  dùng chung.
- Phòng có rương: chạy `./test/run_save_load_tests.ps1`.

## 3. Thông báo khi vào phòng

`ui/room_banner/room_announcement.gd` hiện một thẻ tên phòng ở phía trên màn hình mỗi lần Foxy
vào phòng, sau khi màn hình đen chuyển cảnh mở ra. Phòng mẫu: Coral `room_12` ("BONE HOARD")
và `room_16` (thẻ nguy hiểm).

### Phòng nào có thẻ

Chỉ dùng cho phòng đặc biệt, để thẻ còn có giá trị: Secret (ví dụ 09), Raid, NPC, Boss, phòng
mở đầu vùng, hoặc phòng có cảnh quan riêng. Phòng trung gian và Mobs thường không có. Nếu
layout không ghi phòng nào có thẻ, đề xuất danh sách cho người dùng duyệt trước khi thêm hàng
loạt.

### 2b. Trụ gọi Raid có cổng đá (21, 24, 25)

Vừa vào phòng, mọi cửa trừ cửa Foxy đi qua đã bị đá chặn. Chém trụ thì cửa đó đóng nốt; dọn
xong thì mở hết, và các lần vào sau không chặn nữa.

- `Stage.manual_activation = true`, không có `EntryArea`; trụ là `misty_sync_pillar.tscn` đổi
  script sang `misty_raid_pillar.gd`, gán `stage`.
- Cổng đá đặt như bên dưới và gán đủ vào `Raid/Reward.gates`.
- Thêm `Raid/EntrySeal` (`world/gimmick/raid/raid_entry_seal.gd`): gán `lockdown` và cổng theo
  hướng (`up_gate`, `right_gate`, `down_gate`, `left_gate`). Cửa vào được nhận qua
  `GameManager.arrival_trigger_id`; tải save hoặc hồi sinh thì không chặn trước cửa nào.
- Phòng có `DenseFogZone`: đặt `fog_reveal_radius_meters` cho trụ để người chơi tìm ra.

### Dựng

Thêm vào cuối danh sách con trực tiếp của phòng:

```
[ext_resource type="Script" path="res://ui/room_banner/room_announcement.gd" id="announcement"]

[node name="Announcement" type="Node" parent="."]
script = ExtResource("announcement")
title = "SECRET ROOT HOLLOW"
subtitle = "Something glints between the roots."
accent = Color(0.55, 0.95, 0.85, 1)
```

- **`title`:** tên phòng IN HOA, lấy bản EN từ `display_name` của phòng trong
  `world_map.tres`. Bản VI lấy từ "Tên tạm" trong bảng layout. Ví dụ "Secret Root Hollow" /
  "Hốc Rễ Bí Mật" đã có trong catalog, nhưng bản in hoa là một khóa riêng.
- **`subtitle`:** một câu ngắn nói người chơi sắp gặp gì hoặc cần làm gì, không chỉ tả cảnh.
  Có thể để trống. Không tiết lộ thứ người chơi phải tự tìm (vị trí rương bí mật, lời giải
  quiz), và tuân theo mức tiết lộ §11 của lore.
- **`accent`** theo loại phòng, giữ cùng họ màu với Misty:

  | Loại | Màu gợi ý |
  | --- | --- |
  | Secret / khám phá | xanh ngọc nhạt `(0.55, 0.95, 0.85)` |
  | Raid / nguy hiểm | cam đỏ `(1, 0.42, 0.3)`, như Coral |
  | NPC / an toàn | vàng ấm `(1, 0.78, 0.32)` (mặc định) |
  | Boss | tím `(0.74, 0.56, 1)` |

- Thẻ nguy hiểm của Raid: subtitle mở đầu bằng "Danger · …" (VI "Nguy hiểm · …") và đặt
  `quiet_after` trỏ tới node `RaidLockdown`.
- Không viết code mới cho thẻ. Nếu cần hành vi khác (chỉ hiện lần đầu, chờ cờ cốt truyện), báo
  người dùng trước, vì `room_announcement.gd` là code dùng chung.

### Song ngữ (bắt buộc, theo `AGENTS.md`)

Label của thẻ tự dịch theo văn bản tiếng Anh. Với mỗi `title` và `subtitle` mới, thêm cùng một
khóa vào cả hai catalog:

```
ui/localization/gameplay_en.tres   [&"", &"SECRET ROOT HOLLOW"]: [&"SECRET ROOT HOLLOW"],
ui/localization/gameplay_vi.tres   [&"", &"SECRET ROOT HOLLOW"]: [&"HỐC RỄ BÍ MẬT"],
```

- Viết hai bản như hai câu độc lập, không dịch từng chữ. Dùng tên theo glossary §13 của
  `docs/lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md`.
- Grep catalog trước khi thêm, để không tạo khóa trùng.
- Tiêu đề cỡ chữ 40 và in hoa. Bản VI có dấu nên rộng và cao hơn. Giữ tiêu đề ngắn: chụp thẻ ở
  cả hai ngôn ngữ (trong harness tạm, gọi `TranslationServer.set_locale("vi")` trước khi đổi
  scene) và xem chữ không tràn khỏi dải tối hay đè lên dấu thanh.
- Bản Việt bị `...`, tràn chữ hoặc đọc như máy dịch thì **chưa được coi là xong**.

### Kiểm tra

Chụp màn hình khoảng 1 giây sau khi vào phòng, bằng `screenshot.gd` với thời gian chờ ≥ 1,5 s
(thẻ chờ chuyển cảnh xong rồi trễ 0,35 s). Xem thẻ ở cả EN và VI. Thẻ nguy hiểm của Raid phải
không hiện lại sau khi phòng đã dọn.
