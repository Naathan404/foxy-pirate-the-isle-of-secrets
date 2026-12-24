# Đèn Sao Dẫn Lối: mục tiêu thu thập của Misty Swamp

Misty có một mục tiêu xuyên suốt tương tự Ngọc Triều của [Coral Valley](coral_valley_progression.md):
chiếc đèn ông sao lớn của lễ hội (The Homeward Star) từng soi đường cho người về nhà nay đã vỡ. Năm
cánh kính nằm ở năm khu. Tìm đủ, lắp lại đèn ở `room_03` thì sương chặn đường tới boss tan.
Code nằm trong `world/gimmick/star_lantern/`.

## Luật chơi

| Bước | Điều xảy ra |
| --- | --- |
| 1 | `room_00`: Foxy đi ngang đèn sao nhỏ thì cảnh ngắn tự chạy (một lần): đọc câu khắc, chép bản đồ. Nhiệm vụ "Thắp lại Đèn Sao Dẫn Lối" mở, bản đồ thế giới khoanh năm vùng cần tìm. Bỏ qua cũng không sao: tới sương ở `room_03` hoặc bấm vào đèn lớn cũng mở nhiệm vụ. |
| 2 | Xong thử thách của phòng thì bệ mảnh đèn trồi lên, camera lia tới. Đi vào bệ là nhận. |
| 3 | `room_03`: sương dày chặn cửa nam. Bấm vào đèn để lắp **mọi mảnh đang mang**, không cần đủ năm. Đèn nhỏ ở `room_00` cũng sáng thêm đúng cánh đó. |
| 4 | Đủ năm cánh: đèn bừng sáng, sương tan, cửa xuống `room_05` mở hẳn. Từ đó sương nền của mọi phòng Misty còn 55% (`MistyRoomLook.STAR_LIT_FOG_SHARE`). |

| Mảnh | Phòng | Việc phải làm | `trial_flag` |
| --- | --- | --- | --- |
| Xanh lam (`TIDEGRAVE`) | `24` Bãi Lau Ngập | Đánh: dọn bốn đợt quái | `misty_room_24_raid_cleared` |
| Hổ phách (`FESTIVAL`) | `36` Phố Lễ Hội | Nhắm: trúng 10 đèn trong 20 giây | `misty_room_36_lantern_game_won` |
| Tím (`MUSHROOM`) | `27` Đầm Rêu Cổ | Giữ: trụ đứng vững 60 giây | `misty_room_27_raid_cleared` |
| Xanh ngọc (`STILTS`) | `12` Đầm Làng Nhà Sàn | Nghĩ: cho ba bè cùng nổi | `misty_room_12_rafts_up` |
| Đỏ (`BLOOD`) | `18` Mạch Máu | Đẩy: lăn đá bịt ba khe máu | `misty_room_18_reward_earned` |

Năm phòng cần năm kỹ năng khác nhau. `24`, `36`, `18` nằm trên đường chính; `27` và `12` nằm trên
vòng `01 → 25 → 42 → 06 → 27 → 43 → 38 → 12 → 16` nên không phải đi ngược. Rương cũ của các phòng
này giữ nguyên.

## Thành phần

| Thành phần | Việc |
| --- | --- |
| `MistyStar` | Nguồn duy nhất của cờ, màu và thứ tự cánh sao. Cờ `misty_star_shard_*` (đã nhận) và `misty_star_set_*` (đã lắp) là dữ liệu chính; vật phẩm `star_lantern_shard` chỉ để hiện trong túi. |
| `StarLantern` | Kế thừa `ExitSeal`; `open_flag = misty_star_lantern_lit`. Cờ lắp mảnh được ghi trước hoạt cảnh, thoát giữa chừng không mất mảnh. |
| `StarLanternView` | Khung đèn + năm cánh, dùng chung cho đèn lớn (`03`) và đèn nhỏ (`00`). |
| `StarLanternChart` | Đèn nhỏ có bản đồ khắc ở `00`. |
| `StarShardAltar` | Kế thừa `TrialAltar`; đặt `shard` và `trial_flag`. |
| `MistBank` (`world/effects/`) | Đám sương chặn đường, dùng chung với cổng trụ ở hub (`pillar_gate.tscn`). |

- Save cũ: đã từng vào `room_05` thì cửa mở sẵn; thử thách làm xong từ trước thì bệ đứng sẵn.
- Nhiệm vụ: ba mục `MAIN` (`misty_star`, `misty_star_light`, `misty_heart`) và năm `RUMOR`
  (`misty_rumor_*`) trong `data/quests/story/story_quests.tres`. Tin đồn chỉ nằm trong nhật ký và
  bản đồ (`shown_on_hud` luôn sai) để không hiện năm thẻ liên tiếp.
- Hội thoại: `dialog/world/star_lantern/`. Cốt truyện của đèn không ghi năm và không nhắc Seraphina.

## Thêm hoặc đổi phòng giữ mảnh

1. Instance `star_shard_altar.tscn`, gán `shard`, `trial_flag`; đặt trên đất khô, cách rương và trụ
   từ 3 m, không nằm giữa sân đánh (thân bệ chặn đường khi trồi lên).
2. Sửa `map_room` và mô tả của tin đồn tương ứng (EN + VI), rồi sửa bảng trên.
3. Chạy `misty_bot`: bot nhặt mảnh, lắp đèn và đi qua cửa `03 → 05`.
