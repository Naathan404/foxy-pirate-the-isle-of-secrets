# Save/Load

Game có **ba slot save**. Người chơi chỉ lưu được bằng cách nghỉ ở lửa trại trong room
bật `safe_room`, rồi chủ động chọn **Rest and save**; file được ghi vào slot của lượt
chơi hiện tại. Menu chính có **Continue** và **New Game**, cả hai đều qua bước chọn slot.

## Luồng người chơi

Khi chọn về menu chính, bảng xác nhận cho biết có tiến trình chưa lưu và thời gian từ
lần lưu gần nhất; lượt chơi chưa lưu lần nào có lời nhắc riêng. Đóng cửa sổ game cũng
hỏi xác nhận nếu trạng thái hiện tại khác lần lưu/tải thành công gần nhất. Chọn chơi
tiếp để hủy thoát; game không tự lưu ngoài lửa trại. So sánh diễn ra khi yêu cầu thoát,
không ghi thêm file. Thao tác đóng cửa sổ trong lúc chuyển cảnh được bỏ qua để tránh
cắt ngang quá trình tải; người chơi có thể đóng lại khi chuyển cảnh xong.

Save phiên bản 9 bổ sung `player.inventory.favorites`: danh sách ID có tiền tố
`item:`, `weapon:` hoặc `charm:`. Save phiên bản 8 trở về trước được chuyển đổi với
danh sách yêu thích rỗng. Các khóa được giữ qua chuyển phòng, hồi sinh và Continue.

1. Đi vào room có `safe_room = true` **không** tự lưu.
2. Đứng gần lửa trại, nhãn **Rest** hiện lên; nhấn phím tương tác chung với NPC
   (action `interact`: Space).
3. Trong safe room: game tạm dừng, bảng **Campfire** trượt vào từ bên phải để Foxy và
   bếp lửa vẫn thấy được, không có lớp tối phủ màn hình. Lửa bùng cháy ngay, camera tiến
   gần và đưa Foxy cùng bếp lửa vào giữa phần màn hình bên trái bảng; HUD tạm ẩn. Bảng ghi tên phòng, thanh HP/SP (phần mờ nhấp nháy là lượng sẽ
   hồi), slot sắp bị ghi và ba thẻ lựa chọn. Foxy chuyển sang idle hướng về bếp lửa;
   riêng Visual và camera tiếp tục chạy trong lúc thế giới/điều khiển vẫn dừng.
   - **Rest** (thẻ ghi rõ quái sẽ quay lại): lửa bùng thêm một nhịp trong
     `RestMenu.kindling_seconds`, camera tiến thêm chút nữa và viền màn hình ấm dần. Màn hình tối
     (`fade_out_seconds`), giữ đen kèm dòng `resting_caption` (`dark_hold_seconds`). Trong
     lúc đen, HP và SP hồi đầy, lửa trại này thành điểm hồi sinh và các phòng bắt đầu chu
     kỳ mới (xem [Trạng thái phòng](room_state.md)). Màn hình sáng lại. Nếu lần nghỉ này
     có hồi HP, Foxy ăn cá rồi đứng lên (khoảng 6,5 giây, Escape bị chặn). Sau đó signal
     `CampfireRestPoint.rested` phát, bảng đóng, toast `rested_toast` hiện ngắn, không ghi
     save.
   - **Rest and save**: như Rest, và trong lúc đen còn ghi trạng thái *sau khi đã hồi* vào
     slot hiện tại. Sau khi Foxy ăn xong và đứng lên (nếu có hồi HP), bảng hiện lại với "Game saved." cùng slot, nơi, giờ lưu, hoặc
     "Save failed (...). Your previous save is unchanged."; `save_finished` phát lúc này.
   - **Leave** hoặc Escape đóng bảng, không hồi máu và không ghi gì. Escape bị chặn trong
     lúc đang fade. Gameplay chạy lại ngay; chỉ hình bảng còn trượt ra.
4. Ngoài safe room: bảng chỉ báo "This fire is too exposed. You cannot rest or save
   here." và thẻ **Leave**; không hồi máu, không ghi save.
5. Menu chính: **Continue** bật khi có ít nhất một slot hợp lệ hoặc có bản lưu làm sẵn; dòng dưới nút ghi save
   mới nhất. Bấm Continue hoặc New Game, các nút chính trượt sang trái và mờ dần, logo
   thu nhỏ, ba thẻ slot trượt vào cùng kiểu. **Back** hoặc Escape quay lại.
   - Continue: chỉ chọn được slot hợp lệ, focus ở save mới nhất. Foxy về cạnh đúng lửa
     trại đã lưu. Slot hỏng hiện lý do.
   - New Game: focus ở slot trống đầu tiên. Sau khi chọn slot (và xác nhận nếu ghi đè),
     chọn Thư thả, Phiêu lưu hoặc Thử thách, rồi bấm Bắt đầu. Quay lại không đổi save.
     Độ khó khóa theo bản lưu; ô có dữ liệu và menu tạm dừng hiển thị mức đó.
     Chọn slot đã có save phải xác nhận; file cũ
     chỉ bị thay khi người chơi Rest and save lần đầu.
     Chuyển scene của New Game không sao chép tiến trình từ Player cũ còn trong tree:
     blueprint, vũ khí, inventory và Charm đều lấy cấu hình khởi đầu của Player mới.
     Đi qua phòng và hồi sinh vẫn giữ tiến trình; Continue khôi phục từ slot đã chọn.
   - Nút **X** xóa hẳn một slot sau khi xác nhận (focus mặc định ở Cancel).

Điều kiện save chỉ đọc cờ `safe_room` của room (`BaseRoom`) chứa lửa trại. Checkpoint,
safe location của Charm, metadata, tên scene hay tên node không cấp quyền save.

## Bản lưu làm sẵn

`tools/saves/coral_valley_complete.json` là một lượt chơi đã xong Coral Valley, dùng để vào thẳng
Misty Swamp. Ai mở project cũng thấy thẻ **Đã xong Thung lũng San Hô** ở cuối màn Continue. Bản
xuất ra (Windows, Web, macOS) loại thư mục `tools/`, nên thẻ không hiện ở đó.

- Bắt đầu cạnh lửa trại Castaway Cove, độ khó Phiêu lưu, 1000 vàng. Có dao, cung, Thunderpike;
  27 Charm nhận được ở Coral Valley (4 từ rương và boss, 23 từ Silas); đủ trang nhật ký của vùng.
- Blubberbeard đã bị hạ, chìa Thủy Triều đã đặt lên thạch bàn, mọi rương và Raid của Coral đã xong.
  `built.grass_pillar` đã bật nên cửa trái của Cove mở sang Misty `room_29`. Không có cờ Misty nào.
- File này chỉ được đọc. Lượt chơi lưu vào ô trống đầu tiên, và ô đó chỉ có file sau lần
  **Rest and save** đầu tiên. Đủ ba ô thì thẻ bị khóa cho tới khi xóa bớt một ô.
- Khi thêm cờ hoặc Charm cho Coral Valley, cập nhật cả file này. `GameSaveSnapshot.migrate()` vẫn
  áp dụng như với mọi save.

## Dữ liệu được lưu

| Nhóm | Nguồn sở hữu | Lưu bằng |
| --- | --- | --- |
| Vị trí | Room chứa lửa trại | `location.scene` (đường dẫn `.tscn`) + `location.rest_point` (NodePath từ gốc room tới `CampfireRestPoint`) |
| Độ khó | `GameManager.get_difficulty_id()` | `difficulty`: `relaxed`, `adventure`, `challenge`; khóa theo lượt chơi |
| HP, SP, hướng nhìn | `HealthComponent`, `StaminaComponent`, `Player` | số thực; HP/SP bị kẹp theo max sau khi Charm áp dụng |
| Inventory | `Inventory` | từng ô theo thứ tự: `item_id` + số lượng; sức chứa potion theo tên `Potion.Kind` |
| Potion gắn phím | `PotionComponent` | `item_id` (chỉ khôi phục khi túi còn loại đó) |
| Vũ khí | `WeaponController.collection` | `weapon_id`, `blueprint_unlocked`, `owned`, `forge_id`; vũ khí đang cầm |
| Charm | `CharmRegistry`, `CharmSocketManager` | payload của `CharmProgressionSnapshot`: Charm sở hữu, số socket mở, Charm theo socket |
| Vàng | `GameManager.gold_wallet` | số nguyên |
| Bảng nhiệm vụ | `GameManager.quest_board` | `world.quest_board`: hai ID đề nghị hoặc ID nhiệm vụ đang nhận và bộ đếm; bảng hỏng có danh sách rỗng |
| Khám phá map | `GameManager.map_progress` | danh sách room đã vào, room hiện tại và ghim tùy chọn trong `world.pinned_rooms` (mặc định rỗng) |
| Cờ cốt truyện và công trình | `GameManager.story_flags` | danh sách cờ, gồm ID `built.*` của công trình đã sửa |
| Boss đã hạ | `GameManager.boss_encounters` | boss đã chết, rương đã mở, vị trí rương, phần thưởng chưa nhặt (`item_id`), rương đang chờ là rương đấu lại (`rematch`, save cũ mặc định `false`) |
| Silas | `SilasProgress` | đã gặp, đã mua cung |
| Monster Notes | `NoteProgress` | trạng thái mở theo `note_id`, danh sách trang chưa đọc (`unread`) |
| Phòng | `GameManager.room_states` | `world.rooms`: seed của chu kỳ và đối tượng giữ vĩnh viễn (rương đã mở) theo scene + NodePath; lửa trại đã lưu cũng là điểm hồi sinh |

Thạch bàn dùng bốn cờ `stone_table.ember`, `stone_table.tide`, `stone_table.flora`,
`stone_table.gale` trong `world.story_flags`. Mỗi cờ ghi một key **đã đặt lên bàn**, độc lập
với key còn trong Inventory. `GameManager.set_stone_table_key(key_id, placed)` nhận bốn
`item_id` tương ứng (`key_ember`, `key_tide`, `key_flora`, `key_gale`). Cờ được ghi khi người
chơi chọn **Rest and save**, khôi phục trước khi scene HUB vào tree và xóa khi New Game.
Khi nạp bằng Space, thạch bàn chỉ nhận key tương ứng đang có trong Inventory: key bị lấy khỏi
túi và cờ đã nạp được bật. Bảng F2 (chỉ trong editor) có bốn ô "Carried keys" để thêm
hoặc gỡ key trong Inventory thật khi thử luồng nạp. Nếu túi đầy, không thể thêm key
bằng ô debug. Key Biển
`key_tide` lấy từ Trụ Hải Ấn sau khi hạ Blubberbeard; phải nhặt vật phẩm thì key mới vào
Inventory. Trụ không lưu gì riêng: còn key trong túi hoặc trên thạch bàn nghĩa là đã nhận.
Trận đấu lại không được lưu giữa chừng; thoát game thì quay về trạng thái đã thắng.

### Chưa hỗ trợ (hệ thống chưa tồn tại hoặc chưa có trạng thái bền)

- Quái đã giết và vật đã vỡ: chỉ nhớ trong chu kỳ hiện tại, mà save luôn ghi ngay sau khi
  nghỉ (đầu chu kỳ), nên không cần lưu.
- Nâng cấp khác ngoài socket Charm và sức chứa potion.
- Autosave, cloud save, đổi slot giữa lượt chơi tại lửa trại.

### Cố ý reset khi load

- Chaos (CP): thanh chiến đấu tự giảm khi rảnh, nên luôn bắt đầu từ 0.
- Cooldown Charm/vũ khí, đạn đang bay, trạng thái độc/choáng/trói, buffer input: tạm thời.
- Hàng bày bán của Silas: được rút lại ở lần ghé tiếp theo.
- Cờ debug "Grant All Charms": chỉ dành cho debug build.

## File và định dạng

- Slot: `user://saves/slot_1.json` … `slot_3.json` (`GameManager.SAVE_DIRECTORY`,
  `SAVE_SLOT_COUNT`). Save một slot của bản trước chính là Slot 1. Trên Windows là
  `%APPDATA%/Godot/app_userdata/foxy-pirate-the-isle-of-secret/saves/`.
- JSON, `format = "foxy_pirate_save"`, `version = 10` (`GameSaveSnapshot.VERSION`). Bản 10 chuyển vài cảnh
  Pico từ phần mở đầu sang Coral; save cũ đã nghe thì nhận cờ của cảnh mới (`MOVED_TALK_FLAGS`).
- Save mọi phiên bản mà `location.scene` là Coral Valley `room_00` (phòng này đã bỏ lửa trại) được
  chuyển về lửa trại Hub (`Plaza/Campfire/RestPoint`) khi đọc, kèm `world.current_room`. Bước này
  chạy đầu `migrate()` và không đổi `VERSION`.
- Save v1–v6 nhận `difficulty = "adventure"` khi đọc. Migration chỉ sửa payload trong
  bộ nhớ, không ghi lại file cho tới lần người chơi chủ động lưu. Bản 7 thiếu độ khó,
  sai kiểu hoặc dùng ID khác ba mức quy định bị từ chối trước khi thay đổi phiên.
- Save v1–v4 được chuyển sang số phòng Misty Swamp mới. Bản 6 đọc được cả hai
  nhánh save v5 và giữ nguyên đường dẫn phòng Misty đã đánh số lại.
- `world.death_recovery` lưu túi vàng chưa thu hồi và bài học Pico còn chờ. Khi
  nâng save v1–v5, migration tạo túi rỗng nếu chưa có mục này. Xem
  [cơ chế mất và thu hồi vàng](../gameplay/economy/death_gold_recovery.md).
- Khi đọc save cũ, migration thêm trạng thái phòng cho v1, bảng nhiệm vụ chưa sửa cho v1/v2,
  và cờ `built.water_pillar` + `pico_cove_completed` cho v1–v3: trước v4 Tide Pillar có sẵn,
  nên người chơi cũ giữ đường sang Coral Valley và bỏ qua hướng dẫn phần 2 của Pico.
- Chỉ lưu ID ổn định và giá trị thuần; không lưu node, resource hay instance ID.
  Item và forge được tra lại qua `SaveContentCatalog` (quét `res://data/items` và
  `res://data/weapon/forges`, dùng `ResourceLoader.list_directory` nên chạy được trong
  bản export).

### Ghi an toàn

`SaveGameFile.write()` ghi sang `slot_1.json.tmp`, kiểm tra lỗi trả về, đọc lại và
kiểm tra schema, rồi mới đổi tên đè lên slot. Mọi lỗi ở các bước trước giữ nguyên save
cũ. Nếu tiến trình chết giữa lúc xóa slot cũ và đổi tên, lần đọc sau nhận file tạm đã
được kiểm tra; file tạm hỏng bên cạnh một slot tốt bị bỏ qua.

### Kiểm tra khi đọc

`GameSaveSnapshot.validate()` từ chối toàn bộ save trước khi đổi bất kỳ trạng thái nào
khi: không phải JSON object, sai `format`, thiếu nhóm dữ liệu, sai kiểu, HP ≤ 0, số
lượng/vàng âm hoặc không nguyên, số nguyên vượt độ chính xác JSON (2^53 − 1), socket
vượt `MAX_SOCKET_COUNT`. `version` lớn hơn bản hiện tại trả `ERR_FILE_UNRECOGNIZED`
("newer version"). Trong một save hợp lệ, ID không còn tồn tại (item, vũ khí, forge,
Charm, room, phần thưởng boss) bị bỏ qua kèm `push_warning`; số lượng vượt `max_stack`
bị kẹp; ô thừa so với sức chứa túi được thêm vào ô trống.

Continue còn kiểm tra, sau màn đen và **trước** khi thay scene, rằng room đích có
`CampfireRestPoint` đúng đường dẫn và có Player. Thiếu scene trả `ERR_FILE_NOT_FOUND`
ngay; thiếu lửa trại phát `saved_game_loaded(ERR_DOES_NOT_EXIST)` và giữ nguyên scene
cùng toàn bộ trạng thái hiện tại. Menu chính hiện lý do và không sửa file save.

## Thứ tự khôi phục

1. Đọc + kiểm tra file, kiểm tra scene tồn tại (trước transition).
2. Sau màn đen: kiểm tra lửa trại và Player trong room đích.
3. Kiểm tra cấu trúc PackedScene, không instantiate phòng tạm để kiểm tra. Khôi phục
   trạng thái phiên và độ khó **trước khi instantiate room đích** (`reset_session()`, vàng,
   map, trạng thái phòng và điểm hồi sinh, cờ, boss, Silas, Notes) vì room đọc chúng trong
   `_ready` (ví dụ boss đã hạ, rương đã mở, seed bố cục).
4. Sau `scene_changed`: vũ khí → inventory → potion → Charm (có thể đổi max HP/SP) →
   HP/SP → đặt Foxy tại `Spawn` của lửa trại.

Load không mang theo trạng thái của Player đang có (`PlayerSceneState` bị bỏ qua) và
mỗi nhóm được *thay thế*, không cộng dồn, nên save/load nhiều lần không nhân đôi item,
vàng hay chỉ số Charm.

## API

| API | Ý nghĩa |
| --- | --- |
| `GameManager.save_slots`, `save_slot: SaveGameFile` | Mọi slot và slot của lượt hiện tại; `read()` trả `ReadResult` (`error`, `message`, `payload`, `slot_number`, `describe()`), `exists()`, `write()`, `delete()` |
| `GameManager.select_save_slot(index) -> bool`, `use_save_slots(slots, active)` | Chọn slot hiện tại; thay cả danh sách (test dùng thư mục riêng) |
| `GameManager.save_game(rest_point) -> Error` | Chỉ thành công khi lửa trại ở safe room và Foxy sống trong room đó; `ERR_UNAUTHORIZED` ngoài safe room |
| `GameManager.load_saved_game(source = save_slot) -> Error` | `source` khác slot hiện tại chỉ được đọc (bản lưu làm sẵn); `OK` khi đã nhận yêu cầu; kết quả cuối qua signal `saved_game_loaded(error)` |
| `GameManager.start_new_game(scene_path) -> bool` | Reset phiên, Silas, Notes rồi chuyển scene |
| `GameManager.start_new_game(scene_path, difficulty) -> bool` | Nhận ID độ khó hợp lệ; reset rồi áp dụng trước khi dựng scene. Bỏ tham số dùng Phiêu lưu |
| `GameManager.get_difficulty_id()`, `get_difficulty_profile()` | Đọc mức của lượt chơi; không có UI thay đổi giữa chừng |
| `GameManager.enter_rest_menu()` / `exit_rest_menu()` | Pause của menu lửa trại (`State.REST_MENU`) |
| `CampfireRestPoint.rest(player)` (mở menu), `choose_rest(save)`, `close_menu()`, `is_save_allowed()` | Cùng đường đi với phím tương tác và các nút menu |

### Hình ảnh và không khí lửa trại

Campfire dùng `campfire_dormant.png`: vòng đá, củi cháy dở, than hồng yếu.
`FirePresentation` sở hữu đèn, ánh ấm trên nền, khói mỏng, tàn lửa và ngọn lửa
vẽ riêng `campfire_flame.png`. Lửa cháy ngay khi `fire_tended(player)` phát, tức là lúc
Foxy tương tác (kể cả ở phòng không an toàn), và cháy suốt thời gian bảng mở. Sau
`fire_left`, lửa cháy thêm `burn_seconds` (5 giây) rồi dịu trong `settle_seconds` (3 giây)
về than hồng; chỉ đến gần thì không đốt lửa. `rest_started` làm lửa lóe thêm một lần.

Một giá trị `flicker` (noise liên tục, không phải nhấp nháy theo frame) điều khiển cùng lúc
đèn, ngọn lửa, quầng sáng `Halo` và vùng ấm trên nền, nên cả trại lửa sáng tối cùng nhịp.
Lúc bùng lên có thêm `flare_strength` và chùm tia lửa `Sparks`. Quầng sáng và ngọn lửa ẩn
hẳn khi chỉ còn than. Chỉnh độ sáng, tầm đèn, màu, `flicker_*`, `flare_*` trên node
`FirePresentation`. Mỗi instance có material riêng. Ngọn lửa, quầng sáng và tia lửa được vẽ
trước sau màn hình loading qua `get_warmup_key()` / `get_warmup_visuals()`.

`CampfireRestPoint` giữ/restores process mode của Visual, camera và vùng tương tác;
đóng menu hoặc rời scene đều trả lại. `SceneryVisibility` cũng chạy tiếp để cây che Foxy vẫn
mờ đi. Camera dùng `BoundedFollowCamera3D.begin_close_up()` với điểm giữa Foxy và bếp lửa:
`close_up_distance_scale` 0.5 khi mở bảng, `resting_distance_scale` 0.44 khi đã chọn nghỉ,
không đổi FOV. Vị trí ngang lấy từ `RestMenu.get_stage_anchor()`. Hàng thông viền rừng ở Hub
vẽ gộp bằng MultiMesh nên tự tan khi quá gần camera (`hub_rim_foliage.gdshader`). Không bật
Player physics trong pause. Signal `rest_started` chỉ phục vụ trình diễn;
`rested`/`save_finished`, quyền safe_room và định dạng save vẫn giữ hợp đồng cũ.
Tàn lửa trang trí cũ ở Hub, room_05/07/08 được tắt để không chồng hiệu ứng.

## Scene và cấu hình

- `gameplay/save/campfire_rest_point.tscn` được thêm vào
  `world/biomes/coral_valley/objects/campfire.tscn` (node `RestPoint`, scale 0.5 để
  bù scale 2 của lửa trại). Mọi instance lửa trại đều có tương tác; collision,
  hurtbox, ánh sáng và hiệu ứng phá vật thể giữ nguyên.
- `Spawn` nằm 2.8 m phía trước tâm lửa trại, ngoài `MovementBody` (bán kính 2 m) và
  trong vùng tương tác (bán kính 3.4 m). Test kiểm tra điểm này ở cả 4 room có lửa trại.
- Lửa trại vẫn là `DestructibleProp` với 100000 HP. Nếu bị phá hết máu, nó và điểm lưu
  biến mất tới lần nghỉ hoặc chết sau (xem [Trạng thái phòng](room_state.md)); save cũ
  vẫn tải được vì Continue dựng phòng ở chu kỳ mới.
- Thay đổi contract: `base_room.gd` có `class_name BaseRoom`; `GameManager.State` thêm
  `REST_MENU` (cuối enum); signal `GameManager.saved_game_loaded`;
  `NpcInteractionArea.prompt_text` (mặc định "Talk"); `GoldWallet.restore_balance()`;
  `MapProgress.get_visited_rooms()` / `restore()`; `CampfireRestPoint.get_location()`;
  `GameManager.room_states`; `get_save_data()` /
  `apply_save_data()` / `reset_progress()` cho `SilasProgress` và `NoteProgress`. Không
  thêm autoload hay input action.
- `SilasProgress` và `NoteProgress` vẫn ghi file riêng ngay khi đổi (tương thích test và
  dữ liệu cũ), nhưng slot save là nguồn quyết định khi New Game (reset) và Continue
  (ghi đè bằng dữ liệu trong save).

## Thêm dữ liệu khi có hệ thống mới

1. Xác định nguồn sở hữu duy nhất (node, autoload, Resource) và ID ổn định cho nội dung.
2. Thêm trường vào `_capture_player()` hoặc `_capture_world()` trong
   `gameplay/save/game_save_snapshot.gd`, hoặc một section mới trong `capture()`; chỉ
   ghi kiểu JSON (bool, số, String, Array, Dictionary).
3. Thêm kiểm tra kiểu/biên vào `validate()`.
4. Khôi phục bằng API công khai của hệ thống: trạng thái phiên trong `restore_world()`
   (trước khi room vào tree), trạng thái Player trong `restore_player()` theo đúng thứ
   tự phụ thuộc. Thay thế toàn bộ, không cộng thêm.
5. Đổi layout không tương thích thì tăng `VERSION` và chuyển đổi payload cũ trước khi
   `validate()`.
6. Bổ sung kiểm tra vào `test/fixtures/save_test_sandbox.gd` (`fingerprint()`) và một
   ca biên/ID không hợp lệ trong `test/save_load_edge_test.gd`.

## Kiểm thử

~~~powershell
./test/run_save_load_tests.ps1 -Godot 'C:/path/to/Godot_v4.7.2-stable_win64_console.exe'
# Checkout sạch: thêm -Import để import hai lượt trước.
~~~

| Test | Phạm vi |
| --- | --- |
| [save_load_flow_test.gd](../../test/save_load_flow_test.gd) | Menu thật → New Game → Hub; safe room không tự lưu; phím tương tác mở menu, chọn REST hồi HP/SP mà không lưu, QUIT/Escape không lưu; REST and SAVE; đổi tiến trình rồi Continue khôi phục đủ và đúng chỗ; 3 vòng save/load không nhân đôi; New Game sau khi có save chơi mới và giữ slot |
| [room_state_test.gd](../../test/room_state_test.gd) | Trạng thái phòng, nghỉ, chết/void, rương giữ vĩnh viễn, migration save v1, PropSlot; xem [Trạng thái phòng](room_state.md) |
| [save_load_edge_test.gd](../../test/save_load_edge_test.gd) | Chưa có save; file hỏng/rỗng/sai kiểu; version mới hơn; thiếu scene; thiếu lửa trại; lỗi ghi; ghi dở; lửa trại ngoài safe room (kể cả khi có safe location kiểu checkpoint); từng nhóm dữ liệu với giá trị biên và ID không hợp lệ; spawn ở mọi lửa trại không rơi, không kẹt, không chạm trigger chuyển scene |

Test ghi vào `user://test_saves/<tên>_<thời gian>/`, xóa thư mục đó khi xong và fail nếu
`saves/slot_1.json`…`slot_3.json`, `silas_progress.save` hoặc `monster_notes.save` thật bị thay đổi.
Test dùng `Viewport.push_input()` cho phím tương tác vì `Input.parse_input_event()`
không tới viewport ở chế độ headless.
