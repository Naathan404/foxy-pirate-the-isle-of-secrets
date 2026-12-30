# Tiến trình Coral Valley: Ngọc Triều, cửa bị chặn, bệ thử thách

Coral Valley không còn là một đường thẳng tới boss. Lối từ lửa trại thứ hai (`room_05`) sang
phía boss bị **Cổng Ngọc Triều** chặn tới khi người chơi đặt đủ 5 Ngọc Triều. Năm viên nằm trên năm
**bệ thử thách**: ba ở các thử thách chính, hai ở hai góc xa ít người ghé. Nội dung từng phòng ở
[bố cục Coral Valley](../world/coral_valley_layout.md). Code nằm trong
`world/gimmick/progression/`.

## Luật chơi

| Bước | Điều xảy ra |
| --- | --- |
| 1 | Tới `room_05`, người chơi thấy cổng đá trên cầu tàu phía đông và bệ đá năm hốc ngọc. Lần đầu vào phòng, cutscene tự chạy: camera lia tới bệ, màn hình chớp đen đưa Foxy tới gần (nếu đang ở xa), Foxy đi nốt tới bệ, camera tiến gần, Foxy đọc đúng một câu chữ khắc (`dialog/world/tide_gate/`; phần còn lại do Pico nói ở P06), đặt cờ `coral_valley_pearl_gate_seen` và mở nhiệm vụ ngọc. Từ đó lại gần bệ, chữ nổi cho biết số ngọc đang mang ("Tide Pearls 1/5"). |
| 2 | Mỗi thử thách kết thúc ở một bệ thờ. Đi vào bệ thì lấy ngọc: ngọc vào túi đồ (vật phẩm nhiệm vụ "Tide Pearl", xếp chồng tới 5), có thông báo nhặt đồ, bệ tối đi. |
| 3 | Có đủ 5 viên, tương tác với bệ ở `room_05`: năm hốc sáng lần lượt, đá chìm, cửa mở cho cả lượt chơi. Ngọc rời túi đồ (đã đặt vào cổng). Thiếu ngọc thì màn hình rung nhẹ, không mất gì. |

| Bệ thờ | Phòng | Cờ | Cách tới |
| --- | --- | --- | --- |
| Ngọc Dũng Khí | `room_16` | `coral_valley_pearl_courage` | Bệ trồi lên khi Raid của phòng được dọn. Charm Abyssal Whirlpool nằm trong rương thưởng Raid. |
| Ngọc Trí Tuệ | `room_24` (ẩn) | `coral_valley_pearl_wit` | Dừng bệ quay của `23` đúng chỗ, móc qua mỏm đá cầu tàu sang `24` |
| Ngọc Vực Sâu | `room_13` | `coral_valley_pearl_deep` | Dọn Raid dễ của phòng (nhận Tide Grapple), rồi ba cú Tide Grapple qua chuỗi đảo |
| Ngọc Hàng Dạt | `room_25` | `coral_valley_pearl_wreckwash` | Góc tây nam xa nhất (`18 → 25`): bệ trồi lên khi Raid Đồn Hàng Dạt được dọn |
| Ngọc Lò Rèn | `room_34` | `coral_valley_pearl_forge` | Góc bắc xa nhất (`11 → 32 → 33 → 34`): bệ trồi lên khi Raid Bãi Xỉ được dọn |

Cả hai bệ mới đều tới được mà không cần qua cổng. Save đã mở cổng thì cổng vẫn mở; save đã dọn
Raid `25` hoặc `34` từ trước sẽ thấy bệ đứng sẵn khi quay lại.

Tide Grapple là chìa khóa giữa map: chỉ có trong rương thưởng Raid dễ `room_13`
(`raid_chest_tide_grapple.tscn`; nguồn dữ liệu `fixed_trial_reward`, không phải thưởng boss;
`room_13` nằm ngay trên `05` nên người chơi nhận nó sớm), và cần cho chuỗi đảo của `room_13`,
`room_06` (đường tới boss), đảo rương `room_21` và lối ẩn `room_23` → `room_24`. Các Charm cố
định khác cũng theo nguồn `fixed_trial_reward`: Abyssal Whirlpool ở rương Raid `room_16`
(`raid_chest_abyssal_whirlpool.tscn`) và Arrow Rain ở rương bí mật `room_24`; `room_16` đi bộ tới
được qua `05 → 13 → 14 → 15`. Charm chỉ gắn được ở phòng an toàn,
gần nhất là `room_05`.

## Trạng thái

### Camera báo ngọc xuất hiện sau raid

Ở room `16`, `25`, `34`, khi vừa dọn xong raid và bệ ngọc nổi lên, camera lia tới
Tide Pearl. Camera chỉ bắt đầu sau khi bệ nổi xong hẳn: lia và zoom (thu FOV còn
`0,68` lần) tới ngọc trong `0,7` giây, giữ `1` giây, rồi quay về vị trí theo Foxy và
FOV cũ trong `0,65` giây. Các tham số nằm ở nhóm `Pearl Reveal Camera` trên `TrialAltar`.

Chỉ tín hiệu thắng raid mới chạy nhịp camera này; load save hoặc quay lại phòng đã
dọn không phát lại. Nhặt ngọc trong lúc camera đang lia sẽ kết thúc nhịp báo ngọc
trước khi chuyển sang cảnh nhận ngọc. Rời scene cũng trả camera về chế độ theo Foxy.

### Nhận Ngọc Triều

Chạm bệ có ngọc chạy một chuỗi tự động khoảng 3,5 giây: camera tiến gần và lấy nét
vào bệ/Foxy, ngọc nâng lên trong vòng sóng xanh ngọc và hạt sáng, hiện tên phần thưởng
cùng số ngọc đang mang, rồi bay vào Foxy với vệt sáng và vòng lan tỏa. Camera trở về
đúng vị trí/FOV trước đó. Không cần bấm xác nhận; thế giới tạm dừng trong cảnh nhận,
Foxy vẫn có hoạt ảnh idle và âm thanh nhận ngọc.

`tide_pearl_receive.tscn` trong `world/gimmick/progression/` chứa timeline và zoom
(`zoom_ratio` mặc định 0,72). `TrialAltar.take_seconds` chỉnh thời gian ngọc bay vào
nhân vật. VFX dùng lại icon Tide Pearl, khung tiêu đề phần thưởng và âm thanh nhận
Charm hiện có; không thêm asset âm thanh mới.

Vật phẩm và cờ bệ được ghi trong lượt chơi ngay khi thêm ngọc thành công, trước khi
chạy hình ảnh, nên thoát scene giữa hiệu ứng không cấp trùng hay mất ngọc. Túi đầy thì
không lấy ngọc và không chạy cảnh nhận. Hiệu ứng khôi phục camera, chế độ animation
và pause khi hoàn tất hoặc bị hủy do node rời scene. Việc lưu ra đĩa vẫn qua lửa trại.

- Mọi cờ nằm trong `GameManager.story_flags`: lưu cùng lượt chơi ở lửa trại, New Game xóa.
- Ngọc trong túi đồ được lưu như mọi vật phẩm. Cờ của bệ ghi "đã lấy ngọc ở bệ này", nên bệ
  không cho ngọc lần hai.
- Charm trong rương Raid `room_13`, `room_16` và rương `room_24` không phải loot rơi một lần: loot rơi biến mất khi rời phòng, nên
  chừng nào Foxy chưa sở hữu Charm đó, rương đã mở lại đặt nó ra mỗi lần vào phòng
  (`TreasureChest` làm vậy với mọi charm có `chance = 1`). Rời phòng mà chưa nhặt cũng không mất.
- Cổng mở rồi thì ở mọi lần vào sau, cửa đã mở sẵn.

## Thành phần

| Thành phần | File | Trách nhiệm |
| --- | --- | --- |
| `ExitSeal` | `exit_seal.gd` | Giữ một cửa của phòng đóng tới khi được mở, rồi nhớ bằng `open_flag`. Lúc đóng: tắt chuyển phòng, tường biên khép qua lối đi, và (tùy chọn) dựng `RaidBoulderGate` trên cầu tàu hoặc giấu luôn cầu tàu. Gán `breakable` (một `DestructibleProp`) thì phá vật đó là mở cửa. |
| `TidePearlGate` | `tide_pearl_gate.gd` / `.tscn` | Một `ExitSeal` có bệ đá, ba hốc ngọc và vùng tương tác. Đếm và lấy ngọc từ `Inventory`. |
| `TrialAltar` | `trial_altar.gd` / `.tscn` | Bệ giữ một ngọc (`pearl_flag`), tùy chọn một Charm (`charm_item`). Gán `raid` (`RaidLockdown`) thì bệ chìm dưới đất tới khi Raid dọn xong. Lúc chìm, thân bệ rời không gian vật lý nên không chặn điểm quái trồi. Lớp con đổi điều kiện trồi lên (`_is_trial_passed`, `_await_trial`) và cảnh nhận (`receive_scene`), như bệ mảnh đèn của [Misty](misty_star_lantern.md). |
| `SecretReefWall` | `secret_reef_wall.tscn` / `.gd` | Dãy đá nứt rộng bằng miệng cầu tàu, có ánh lấp lánh, dùng làm `breakable` cho lối bí mật (`room_11`). Là một `DestructibleProp` chung một thanh máu: đánh vào đâu cũng tính, `extra_rocks` cùng nảy, đổ bóng và vỡ với tảng giữa (`visual_root`). |
| `GuardedReefWall` | `guarded_reef_wall.gd`, `slag_heap_wall.tscn` | `SecretReefWall` chỉ phá được khi Raid của phòng (`lockdown`) đã dọn xong; trước đó không nhận sát thương và không lấp lánh (`glints`). Dùng ở `room_34`, lối vào kho lậu `room_37`. |
| Vật phẩm | `data/items/quest/tide_pearl.tres` | "Tide Pearl", loại nhiệm vụ, tối đa 3. |

`BaseRoom` có thêm `set_exit_sealed(direction, sealed, hide_path)` và `is_exit_sealed(direction)`:
đóng riêng một cửa (`UP`, `RIGHT`, `DOWN`, `LEFT`), độc lập với `set_exits_locked` của Raid.
`RaidLockdown` có thêm `is_cleared()`. `RaidBoulderGate` có thêm `set_closed_immediately()`.
`NpcInteractionArea` có thêm `set_prompt_text()`.

## Phòng an toàn

Ở `room_01`, node `CampfireBeacon` (`gameplay/save/campfire_beacon.gd`) chỉ vào lửa trại bằng mũi
tên nhún, vòng sáng trên đất và chữ "Rest by the fire". Lại gần thì mũi tên ẩn để nhường nút
"Rest". Chọn nghỉ lần đầu đặt cờ `coral_valley_campfire_pointed_out` và gỡ hẳn dấu chỉ.

Chỉ phòng có lửa trại là phòng an toàn: `room_05`, `room_07` (Trại Cuối Bờ, có Silas).
`room_01` thành phòng an toàn khi raid đầu tiên đã dọn và Pico đã dạy xong bản đồ: `RaidCampfire`
(`kindle_after_flag = pico_valley_map_taught`) bật lửa trại `Camp/Campfire` sau lời Pico, nên
thẻ báo lửa trại và mũi tên chỉ lửa không chồng lên hội thoại. `room_00` không có lửa trại.
`room_28` thành phòng an toàn khi raid của nó đã dọn: `RaidCampfire` bật lửa trại
`RedoubtCamp/Campfire` (node cố định trong scene, nên save cạnh nó tải lại được).
Phòng boss `room_08` (`BlubberbeardArenaRoom`) trở thành phòng an toàn khi boss đã bị hạ: lửa
trại `VictoryCamp/Campfire` bùng lên ở giữa đảo và quyền đổi Charm bật ngay. Trước đó lửa trại ẩn
và tắt hẳn (không va chạm, không tương tác). Rương boss cho 10–20 vàng, Kraken March và Nhật ký
Thủy Triều; Chìa khóa Thủy Triều lấy tại Trụ Hải Ấn. Trại, trụ và đấu lại: xem
[phòng boss](../world/coral_valley_layout.md). Pico chỉ bay xuống sau khi thẻ nhật ký và Kraken
March đã hiện xong.

Hai cột móc bắc qua cầu gãy của `room_08` (`grapple_posts`) tắt tương tác khi trận
đấu bắt đầu và bật lại khi boss chết. Code hiện tại không yêu cầu nghỉ lửa trại để
làm cột trồi lên; không dùng cờ `coral_valley_victory_rested`.

## Gặp Pico trên đường

Cốt truyện theo [Narrative Context](../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
đã đồng bộ GDD gửi ngày 08/12/2026. Foxy tìm danh vọng và bí mật; cuộc đối đầu với
Blubberbeard chỉ mở đầu sự hoài nghi, không khiến cậu lập tức hiểu toàn bộ lời nguyền.
Pico giúp đỡ nhưng còn né tránh vì sợ bị bỏ lại. Mốc thú nhận sau ba Ancient Key thuộc
các vùng tiếp theo, chưa được nối trong tiến trình Coral hiện tại.

`gameplay/npcs/pico/pico_coral_encounter.gd` là luồng đang được nối vào GameManager.
Mọi cảnh khóa di chuyển của Foxy tới hết thoại. P09 và P10 có tùy chọn giữ phòng tới hết thoại.

| Cảnh | Bắt đầu khi | Vị trí |
| --- | --- | --- |
| P05a | Lần đầu nói chuyện với Silas xong; sau Pico mới mở quầy | Ngay phòng Silas |
| P05b | Lượt ghé đầu tiên: đóng quầy, nhận quà Charm và xong hướng dẫn gắn | Ngay phòng Silas |
| P05D | Đóng quầy ở một lượt ghé Silas về sau | Ngay phòng Silas |
| Màn sương | Lần đầu nghỉ ở lửa trại Coral (ở `room_05` thì chờ chuyện bệ ngọc xong) | Thường là `room_01` |
| Ước mơ | Lần đầu vào phòng khi chưa hạ boss | `room_07` |
| P06A | Đọc xong chữ khắc trên bệ Ngọc Triều; Pico đã đứng sẵn cạnh bệ | `room_05` |
| P06B–E | Nghỉ ở lửa trại sau P06A (bắt buộc: bệ chưa nhận ngọc và phòng bị khóa tới lúc đó); mở Nhật ký Pico | `room_05` |
| P08a | Nói chuyện lần đầu với Tortuga qua song sắt xong | `room_33` |
| P08b | Giải cứu và nghe lời cảm ơn của Tortuga xong | `room_33` |
| P09 | Đặt đủ năm Ngọc Triều, mở cổng | `room_05` |
| P10 | Hạ boss rồi rời `room_08` bằng chuyển phòng | Phòng vừa đến |
| P10b | Trở về HUB sau khi hạ boss | Castaway Cove |

P10 có câu thay thế nếu chưa lấy chìa khóa. Mỗi cảnh được đánh dấu khi nói xong;
thoát game hoặc chuyển phòng trước khi bắt đầu không có nghĩa đã nghe cảnh đó.
Bài bản đồ, Tide Grapple và mất vàng vẫn theo guide riêng, xem [Pico](../gameplay/npcs/pico.md).

Sau boss, Silas có `after_blubberbeard.dtl`, cờ `silas_after_blubberbeard_heard`.
Luồng Pico song song từ nhánh merge và các timeline NPC không được sử dụng đã được dọn.
Các cảnh trong bảng dùng `PicoCoralEncounter`; không có cảnh Pico riêng tại lửa trại boss.

## Thêm một cửa bí mật hoặc một bệ thử thách

1. Cửa bí mật: thêm node `ExitSeal` vào phòng, gán `room`, `exit`, một `open_flag` duy nhất
   (`coral_valley_room_XX_…`), `hide_path_while_sealed = true` và `breakable`. Đặt
   `secret_reef_wall.tscn` (hoặc vật phá được khác) ở chỗ cầu tàu gặp đảo. Phòng có Raid thì dùng
   `slag_heap_wall.tscn` và gán `lockdown`. Phòng ẩn phía sau đặt
   `hidden = true` trên bản đồ thế giới.
2. Bệ thử thách: instance `trial_altar.tscn`, gán `pearl_flag` duy nhất. Muốn bệ chỉ xuất hiện sau
   Raid thì gán `raid`. Nếu đổi số ngọc cần, sửa `pearls_required` và số hốc của cổng cùng lúc.

## Kiểm tra

Không có test tự động riêng. Khi sửa, chạy lại `check_raid.gd` cho `room_13` và `room_16`, và thử trong game:
lấy ngọc ở bệ, đặt ngọc ở `room_05` với 2 rồi 3 viên, phá vách `room_11`,
đánh đống xỉ `room_34` trước và sau Raid, vào lại các phòng đó.
