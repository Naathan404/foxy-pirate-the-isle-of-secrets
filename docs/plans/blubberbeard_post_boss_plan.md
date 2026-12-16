# Kế hoạch: Sau khi hạ Captain Blubberbeard (`room_08`)

Trạng thái: đã xong bước 1–6 (trụ Hải Ấn đã dùng hình vẽ 2D); bước 7 đã xong hình trụ, âm thanh, tài liệu và test (`test/blubberbeard_post_boss_test.gd`). Đấu lại dùng màn
chuyển cảnh mờ sẵn có; chưa có sóng phủ màn hình và cảnh boss trồi lên từ xoáy nước.

## 1. Kết quả cần đạt

- Giữa phòng mọc **Trụ Hải Ấn**, giữ Chìa khóa cổ đại Thủy Triều. Hai bên có lửa trại và
  trụ đá dịch chuyển (đã sửa sẵn).
- Trụ hiện lên thì camera lia tới, zoom vào trụ rồi lùi ra cho thấy toàn cảnh.
- Sau khi nhận chìa, trả nguyên liệu Coral Valley tại trụ để đấu lại boss.
- Khi đấu lại, trụ, lửa trại và trụ dịch chuyển biến mất kèm hiệu ứng; thắng thì hiện lại.
- Rương đã mở sẽ không còn khi người chơi quay lại phòng.

## 2. Phần thưởng và chi phí

| Nguồn | Lần đầu | Đấu lại |
|---|---|---|
| Rương | 10–20 vàng, 2 đá nguyền, Charm Kraken March, nhật ký | **30 vàng** |
| Trụ Hải Ấn | Chìa khóa cổ đại Thủy Triều | Không có |

Chi phí mỗi lần đấu lại (85 món):

| Nguyên liệu | Số lượng | Nguồn |
|---|---|---|
| San hô | 5 | San hô |
| Dừa | 10 | Cây dừa |
| Gỗ | 10 | Cây dừa, khúc gỗ |
| Sợi | 10 | Rong biển, cỏ |
| Sỏi | 10 | Đá |
| Càng cua | 10 | Cua |
| Vỏ cua ẩn sĩ | 10 | Cua ẩn sĩ |
| Xương | 10 | Xương San Hô |
| Túi thuốc súng | 10 | Thùng thuốc súng |

Đạn đại bác không có nguồn rơi từ quái hay vật thể trong Coral Valley, đá nguyền thì có ở
mọi vùng, nên không tính. Tên hiển thị lấy từ bản dịch sẵn có của vật phẩm.

Giả định: trả nguyên liệu lúc bấm đấu, thua thì không hoàn lại.

Trận đấu lại là ký ức do thủy triều tái hiện. Dòng "Boss không hồi sinh để farm" trong
lore §6.1 cần được chủ dự án cập nhật.

## 3. Thiết kế chính

**Trạng thái.**

- Đã hạ boss: `boss_encounters[captain_blubberbeard].defeated` (đã có).
- Đã nhận chìa: có `key_tide` trong túi hoặc `has_stone_table_key(&"key_tide")`.
- Rương đang chờ mở là rương đấu lại: thêm trường `rematch` vào trạng thái boss và save,
  mặc định `false` cho save cũ.
- Đang đấu lại: cờ tạm trong `GameManager`, không lưu. Thoát game giữa trận thì quay về
  trạng thái đã thắng.

**Đấu lại bằng cách tải lại phòng.** Boss đã bị `queue_free`, còn cutscene, bão và thanh
máu đều nối tới nó lúc `_ready`. Trình tự: ba công trình chìm và tắt → sóng phủ màn hình →
tải lại `room_08` với cờ đấu lại → boss trồi lên từ xoáy nước.

## 4. Các bước

Mỗi bước chạy được và kiểm tra được riêng.

### Bước 1: Rương

- `reward_chest.tscn`: bỏ `key_tide` khỏi `rewards`.
- Mới: `rematch_reward_chest.tscn` với `gold_min = gold_max = 30`, `cursed_stone_count = 0`,
  không vật phẩm, không nhật ký.
- `world/objects/treasure_chest.gd`: cho `cursed_stone_count` xuống 0 và bỏ qua khi bằng 0.
- `boss_encounter.gd`: rương đã mở thì không dựng lại. Charm hoặc nhật ký chưa nhặt vẫn
  hiện lại trên sàn, nếu không người chơi mất hẳn. Nhật ký hiện không được lưu trong
  `items`, nên dựng lại theo việc người chơi đã có nó trong sổ hay chưa.
- Rương chưa mở thì vẫn còn khi quay lại.

Bước 1 và 2 phải vào cùng một commit, nếu không game mất chìa.

### Bước 2: Trụ Hải Ấn

- Mới: `world/biomes/coral_valley/boss_arena/tide_seal_pillar.gd` và `.tscn`, gồm sprite,
  va chạm, vùng tương tác (`NpcInteractionArea`) và mốc đến (`SceneChangeTrigger`).
- Trạng thái: ẩn → trồi lên → đang giữ chìa → trống (cho gọi linh hồn).
- Nhận chìa: trụ sinh một `ItemPickup` để dùng lại màn nhận thưởng hiện có.
- Người chơi rời phòng trước khi nhặt thì trụ vẫn giữ chìa.
- Save cũ còn chìa nằm trong `items` của boss: bỏ mục đó để không có hai chìa.

### Bước 3: Cảnh trụ hiện lên

Chạy sau mỗi trận thắng, kể cả đấu lại. Vào lại phòng thì công trình hiện sẵn.

1. Khóa điều khiển, biển lặng (`CutsceneStage`).
2. Camera lia tới giữa phòng và zoom vào (`frame_camera`).
3. Trụ trồi lên: sàn rung, nước xoáy, rãnh khắc sáng.
4. Camera lùi ra đủ thấy cả ba công trình; lửa trại và trụ dịch chuyển bùng lên.
5. Camera về Foxy, trả điều khiển.

- `room_08.tscn`: trụ ở giữa, `VictoryCamp` dời sang trái, trụ dịch chuyển sang phải.
- Rương mọc ở chỗ boss chết: đẩy ra nếu chồng lên công trình.
- Cần kiểm tra `frame_camera` có lùi xa hơn khung thường được không.
- Câu Foxy soi bóng nước là hội thoại VI/EN trong `dialog/`, phát một lần sau khi nhận chìa.

### Bước 4: Trụ đá dịch chuyển

- Mới: `data/buildings/coral_blubberbeard_waystone.tres`, `travel_scene` là `room_08`.
- Thêm vào `WAYSTONES` trong `gameplay/buildings/building_site.gd`.
- Đặt `building_site.tscn` trong `room_08`, ẩn tới khi thắng; bật cờ sửa khi trụ hiện.
- `world/components/scene_exit_catalog.gd`: `has_waystone_arrival` hiện chỉ nhận phòng an
  toàn sẵn hoặc phòng Raid. Cần nhận thêm đấu trường này.
- Save cũ đã hạ boss: bật cờ sửa khi vào phòng.

### Bước 5: UI đấu lại

Dùng cùng giao diện với menu sửa công trình (`building_menu.tscn`):

- Theme `inventory_menu_theme.tres`, cùng nền, cỡ chữ và kiểu nút.
- Mỗi nguyên liệu một dòng: icon, tên, `đang có / cần`; thiếu thì tô đỏ `MISSING_COLOR`.
- Tách phần dựng dòng chi phí của `_add_cost` ra `ui/shared/` để hai menu dùng chung.
- Chín dòng xếp hai cột để không tràn màn hình.
- Nút **Đấu** bị khóa khi thiếu; `Esc` hoặc **Để sau** để đóng. Mở menu thì tạm dừng game
  (`enter_facility_menu`).
- Chi phí là `Dictionary[BaseItem, int]` đặt trên trụ, chỉnh được trong Inspector. Trừ đủ
  tất cả hoặc không trừ gì.

### Bước 6: Đấu lại

- `GameManager`: thêm cờ tạm và hàm tải lại `room_08`, đặt Foxy ở mốc giữa phòng.
- Hiệu ứng biến mất: trụ chìm xuống nước kèm bọt, trụ dịch chuyển tan thành cột sáng, lửa
  trại tắt kèm khói. Chạy xong mới tải lại phòng.
- `boss_encounter.gd`: có cờ thì giữ boss và đổi `boss.reward_chest` sang rương đấu lại;
  thắng thì đặt `opened = false`, `rematch = true`.
- `blubberbeard_arena_room.gd`: có cờ thì coi như chưa thắng (không an toàn, ẩn ba công
  trình, khóa móc neo, cầu đã gãy sẵn).
- Chỉ cho đấu lại khi rương trước đã mở và không còn Charm, nhật ký nằm trên sàn.
- Đoạn thoại mở màn tự bỏ qua nhờ cờ `blubberbeard_intro_seen`.
- Thua: hồi sinh ở lửa trại trong phòng, ba công trình hiện sẵn. Cần ghi điểm hồi sinh khi
  bắt đầu đấu lại.
- `pico_coral_encounter.gd`: bỏ qua cảnh P10 khi đích chuyển phòng cũng là `room_08`.

### Bước 7: Art, âm thanh, chữ, tài liệu

- Art trụ (hai trạng thái: có chìa, trống). Xem concept trước khi đưa vào game, tối ưu
  dung lượng theo `AGENTS.md`.
- Chữ mới, thêm vào `gameplay_en.tres` và `gameplay_vi.tres`:

| VI | EN |
|---|---|
| Trụ Hải Ấn | Tideseal Pillar |
| Lấy chìa khóa | Take the key |
| Gọi lại linh hồn | Summon his spirit |
| Đấu lại với Thuyền trưởng Blubberbeard. Nguyên liệu sẽ không được hoàn lại. | Fight Captain Blubberbeard again. Materials are not refunded. |
| Đấu | Fight |
| Để sau | Not now |

- Cập nhật `docs/world/coral_valley_layout.md`, `docs/systems/base_building.md`,
  `docs/gameplay/economy/monster_notes.md`, `docs/systems/save_system.md`.

## 5. Kiểm tra

- Sửa `test/blubberbeard_boss_test.gd` và `test/boss_encounter_test.gd` theo phần thưởng và
  cách dựng rương mới.
- Chạy gdlint toàn bộ script và các test save/load.
- Chơi thử bằng tay, cả EN và VI:
  1. Hạ boss lần đầu, xem cảnh camera, mở rương, nhận chìa, đặt vào Thạch bàn.
  2. Rời phòng rồi quay lại: rương đã mở biến mất, rương chưa mở còn.
  3. Menu đấu lại khi thiếu và đủ nguyên liệu, kiểm tra số bị trừ.
  4. Đấu lại: thắng (30 vàng), thua, thoát game giữa trận.
  5. Dịch chuyển đi và về `room_08`.
  6. Save cũ: đã lấy chìa; đã hạ boss nhưng chưa lấy chìa.
