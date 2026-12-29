# Đèn Sao Dẫn Lối: mục tiêu thu thập của Misty Swamp

Misty có một mục tiêu xuyên suốt tương tự Ngọc Triều của [Coral Valley](coral_valley_progression.md):
chiếc đèn ông sao lớn của lễ hội (The Homeward Star) từng soi đường cho người về nhà nay đã vỡ. Bốn
trong năm cánh kính nằm ở bốn khu ngoại ô; cánh đỏ vẫn còn trên đèn. Tìm đủ, lắp lại đèn ở `room_35` thì
sương chặn cổng thành phố tan.
Lai lịch của đèn: [cốt truyện Misty Swamp](../lore/FOXY_PIRATE_MISTY_SWAMP_STORY_2026-12-26.md).
Code nằm trong `world/gimmick/star_lantern/`.

## Luật chơi

| Bước | Điều xảy ra |
| --- | --- |
| 1 | `room_35`: Foxy tới gần đèn lớn thì cảnh ngắn tự chạy (một lần): đọc câu khắc, rồi Pico tới (M02). Nhiệm vụ "Thắp lại Đèn Sao Dẫn Lối" mở, không khoanh chỗ nào có mảnh. Phòng giữ mảnh mà Foxy đã đi qua thì hiện luôn trong nhật ký và trên bản đồ (`27` nằm trên đường chính nên thường có sẵn); các chỗ còn lại tự tìm hoặc mua tin của Silas ở `09` và `38`, 75 vàng một tin. Pico nói rõ hai cách này trong M02; sau đó tương tác lại với đèn khi còn thiếu mảnh thì Foxy tự nhắc (`star_missing`). Trước đó không phòng nào nhắc tới đèn. Bốn mảnh nhặt được theo thứ tự nào cũng được, cả khi chưa từng tới 35: bệ trồi lên ngay khi xong thử thách. |
| 2 | Xong thử thách của phòng thì bệ mảnh đèn trồi lên, camera lia tới. Đi vào bệ là nhận. |
| 3 | `room_35`: sương dày chặn cửa tây, lối duy nhất vào thành phố. Lại gần đèn thì chữ nổi báo số mảnh đã tìm ("Mảnh Đèn Sao 1/4"). Đủ bốn mới lắp được, lắp một lượt như Ngọc Triều. |
| 4 | Đủ bốn mảnh: đèn bừng sáng, sương tan, cửa sang `room_36` mở hẳn. Từ đó sương nền của mọi phòng Misty còn 55% (`MistyRoomLook.STAR_LIT_FOG_SHARE`). |

| Mảnh | Phòng | Việc phải làm | `trial_flag` |
| --- | --- | --- | --- |
| Xanh lam (`TIDEGRAVE`) | `24` Bãi Lau Ngập | Đánh: dọn bốn đợt quái | `misty_room_24_raid_cleared` |
| Hổ phách (`FIELDS`) | `15` Cầu Rễ Đứt | Nghĩ: rút nước ruộng, thắp bốn trụ | `misty_room_15_south_path_open` (tên cũ, giữ để không hỏng save) |
| Tím (`MUSHROOM`) | `27` Đầm Rêu Cổ | Giữ: trụ đứng vững 60 giây | `misty_room_27_raid_cleared` |
| Xanh ngọc (`STILTS`) | `12` Đầm Làng Nhà Sàn | Nghĩ: cho ba bè cùng nổi | `misty_room_12_rafts_up` |

Hai phòng đánh, hai phòng giải đố, đều nằm trước cổng ở `35`. `27` nằm trên đường chính; `24` và `12`
nằm trên vòng nam `33 → 34 → 11 → 24 → 43 → 38 → 12 → 16`; `15` nằm trên vòng bắc
`06 → 30 → 19 → 31 → 15 → 26 → 04 → 33`. Rương cũ của các phòng này giữ nguyên.

## Thành phần

| Thành phần | Việc |
| --- | --- |
| `MistyStar` | Nguồn duy nhất của cờ, màu và thứ tự cánh sao. Cờ `misty_star_shard_*` (đã nhận) và `misty_star_set_*` (đã lắp) là dữ liệu chính; vật phẩm `star_lantern_shard` chỉ để hiện trong túi. |
| `StarLantern` | Kế thừa `ExitSeal`; `open_flag = misty_star_lantern_lit`. Cờ lắp mảnh được ghi trước hoạt cảnh, thoát giữa chừng không mất mảnh. `notice_area` phát cảnh đọc bản đồ, `mist_approach` phát cảnh thấy sương. |
| `StarLanternView` | Khung đèn, bốn cánh theo mảnh và cánh đỏ luôn sáng (`kept_point`). |
| `StarShardAltar` | Kế thừa `TrialAltar`; đặt `shard` và `trial_flag`. Mảnh trên bệ và lúc nhận có màu của cánh đèn (`SHARD_TEXTURES`); trong túi các mảnh gộp một ô nên dùng chung icon hổ phách. |
| `MistBank` (`world/effects/`) | Đám sương chặn đường, dùng chung với cổng trụ ở hub (`pillar_gate.tscn`). |

- Save cũ: đã từng vào `room_36` thì cửa mở sẵn; thử thách làm xong từ trước thì bệ đứng sẵn.
- Nhiệm vụ: ba mục `MAIN` (`misty_star`, `misty_star_light`, `misty_heart`) và bốn `RUMOR`
  (`misty_rumor_*`) trong `data/quests/story/story_quests.tres`. Tin đồn hiện khi đã đọc
  bản đồ ở `35` **và** (nghe Silas kể `misty_rumor_heard_*`, đã vào phòng đó, hoặc đã lấy mảnh). Chỉ tin
  mua mới lên thẻ HUD (`shown_on_hud`), để không hiện nhiều thẻ liên tiếp lúc nhiệm vụ mở.
- Hội thoại: `dialog/world/star_lantern/`. Cốt truyện của đèn không ghi năm và không nhắc Seraphina.

## Thêm hoặc đổi phòng giữ mảnh

1. Instance `star_shard_altar.tscn`, gán `shard`, `trial_flag`; đặt trên đất khô, cách rương và trụ
   từ 3 m, không nằm giữa sân đánh (thân bệ chặn đường khi trồi lên).
2. Sửa `map_room` và mô tả của tin đồn tương ứng (EN + VI), rồi sửa bảng trên.
3. Chạy `misty_bot`: bot nhặt mảnh, lắp đèn và đi qua cửa `35 → 36`.
