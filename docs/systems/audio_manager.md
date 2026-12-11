# AudioManager — ghi chú triển khai


## Cơ chế phát

- Tạo sẵn ba pool: 12 tiếng SFX thường, 16 tiếng SFX 3D và 4 tiếng UI.
- Ưu tiên slot rảnh; khi pool đầy, thay một tiếng theo thứ tự vòng tròn.
  Không tạo thêm node mỗi lần gọi và không xếp hàng tiếng để phát trễ.
- Tiếng phát hết tự nhả tham chiếu stream; node được giữ lại để tái sử dụng.
- SFX gameplay tạm dừng cùng SceneTree khi mở inventory. Lệnh phát SFX mới
  trong lúc pause bị bỏ qua. Tiếng UI vẫn phát và kết thúc bình thường.
- Cue thoại Dialogic có một player riêng trên bus `UI`. Câu mới thay cue cũ.
  UI riêng của Pico phát tiếng theo số chữ vừa hiện, dừng ngay khi bỏ qua dòng.
  Khi Pico nói, tiếng chim phát ở đầu câu cùng tiếng gõ chữ. Nhắc nhanh của Pico
  phát tiếng chim cách nhau ít nhất 650 ms.
- Audio thuộc autoload, nên có thể phát hết dù item, projectile hoặc VFX gọi nó
  đã bị xóa. SFX đang phát cũng có thể kéo dài sang scene kế tiếp; gọi
  `stop_all_sfx()` trước khi đổi scene nếu muốn cắt toàn bộ.
- Dùng `default_bus_layout.tres` với bốn bus `SFX`, `UI`, `Music` và `Ambience` gửi về `Master`.
  Godot tự nạp file bus mặc định này khi khởi động.
- Tiếng phóng dao và trúng đòn dùng pool của manager. Node `ThrowVFX` giữ mức
  âm lượng riêng cho hai cue.
- Giữ phạm vi nghe 3D phù hợp camera Foxy: `unit_size = 32`, `max_distance = 80`.

## Cách sử dụng

```gdscript
const THROW_SOUND: AudioStream = preload("res://assets/audio/combat/dagger_throw.wav")

# SFX không theo vị trí: stream, volume_db, pitch_scale.
AudioManager.play_sfx(THROW_SOUND, -9.0)

# SFX tại vị trí trong thế giới. Vị trí là một snapshot, không đi theo caller.
AudioManager.play_sfx_3d(THROW_SOUND, global_position, -9.0, randf_range(0.96, 1.035))

# Tiếng nút/menu: dùng stream phù hợp, phát được cả khi inventory đang mở.
AudioManager.play_ui(THROW_SOUND, -12.0)

# Dừng cả SFX gameplay và UI, nhả stream, trả các cursor về đầu pool.
AudioManager.stop_all_sfx()
```

Các hàm `play_*()` trả lại player vừa dùng, hoặc `null` nếu stream rỗng / SFX
bị chặn khi pause. Player thuộc pool: không `free()` / `queue_free()` hoặc giữ
làm handle lâu dài, vì lần phát tiếp theo có thể tái sử dụng nó.

`volume_db` mặc định `0`, giới hạn `-80..6`; `pitch_scale` mặc định `1`, giới hạn
`0.01..4`. Dùng stream one-shot cho SFX/UI. Stream loop sẽ giữ slot cho tới khi
bị thay thế hoặc dừng, nên chưa dùng API này để quản lý ambience hay nhạc nền.

Trong script `SceneTree` test chạy bằng `--script`, truy cập
`root.get_node("AudioManager")` sau `_initialize()` (qua `call_deferred`) để tránh
vấn đề compile tên singleton trước khi autoload đã được khởi tạo.

## Chỉnh âm lượng

- Chỉnh từng tiếng ở tham số `volume_db`; dagger vẫn có `Throw Volume Db` và
  `Hit Volume Db` trên node `ThrowVFX`.
- Chỉnh cả nhóm ở Audio dock bằng các bus `Master`, `SFX`, `UI`, `Music` và `Ambience`.
- Bus `SFX` có gain +2,5 dB. Master giới hạn đỉnh ở −1 dB khi nhiều tiếng
  phát cùng lúc. Nhạc khám phá dùng hệ số 0,13; nhạc boss có mức riêng.
- Chỉnh số slot / phạm vi 3D bằng các export ở `audio_manager.gd`; thay số lượng
  pool trước khi `_ready()` chạy, rồi khởi động lại game để tạo lại pool.

## Kiểm tra trong Godot

- Từ Landing sang Main Menu, nghe track tiếp tục từ vị trí đang phát.
- Chạy, dash và nhận đòn trong Coral Valley. Thử pause và mở inventory để
  kiểm tra cue UI khi gameplay đang tạm dừng.
- Đổi phòng trong Coral Valley, sang Misty Swamp và vào trận Blubberbeard để
  kiểm tra track, loop và crossfade.

## Nhạc nền và ambience

- Landing và Main Menu dùng cùng track `title_menu.ogg`. Castaway Cove và các
  phòng trong HUB dùng `castaway_cove.ogg` với loop gió nhẹ. Wreckwake Shore
  có track mở đầu riêng. Mưa thuộc scene `ShoreRain` và dừng khi rời cảnh.
- Coral Valley lần lượt phát `coral_valley.ogg` (sáo và marimba),
  `coral_smugglers_run.ogg` (dây gảy và bộ gõ) và `coral_low_tide.ogg` (dây
  kéo và kèn). Giữa hai bài nghỉ 18–32 giây chơi, trong lúc sóng và SFX vẫn
  phát bình thường. Misty Swamp, Smithy Mountain và Frostwind Graveyard có
  track riêng.
- Đi giữa các phòng cùng khu vực giữ vị trí phát hoặc thời gian nghỉ còn lại.
  Khi đổi khu vực, các track
  chuyển âm lượng trong 0,85 giây. Nhạc và ambience tiếp tục khi mở inventory
  hoặc pause menu.
- Sóng Coral Valley đã được lọc bớt dải cao. Tiếng hải âu phát riêng trên bus
  `Ambience` ở Castaway Cove và khi khám phá Coral Valley, sau mỗi 45–85 giây
  chơi. Bộ đếm giữ nguyên khi đi giữa các phòng Coral Valley và đợi khi game
  tạm dừng. Tiếng hải âu dừng khi vào trận boss hoặc rời vùng ven biển.
- Arena Blubberbeard tắt nhạc khi bước vào phần thoại mở màn. Mỗi phase có
  track chiến đấu riêng. Phase 3 tắt nhạc lúc cắt cảnh bắt đầu và vào track
  mới khi cơn bão lộ diện. Nhạc dừng lúc boss gục, rồi phát cue chiến thắng
  khi rương xuất hiện. Ambience bờ biển vẫn phát trong trận.
- Ba track khám phá Coral Valley có `Loop` tắt để phát tín hiệu kết thúc.
  Nhạc các khu vực khác, nhạc boss và ambience dùng loop. SFX và UI phát one-shot.

## Điểm phát SFX

- Foxy phát dash khi state đã chấp nhận dash. Dagger, Harpoon và Crescent Cleave
  phát tiếng vung khi đòn bắt đầu. SFX trúng đòn chỉ phát khi đã áp dụng sát thương.
- Dagger có cue riêng cho chém thường và đòn kết combo. Harpoon có âm đâm và
  âm trúng riêng. Đòn vào vật thể dùng cue của vật liệu, còn bia tập phát thêm
  âm trúng của vũ khí. Meteor Staff có tiếng đá va riêng lúc thiên thạch chạm đất.
- Bước chân chạy theo quãng đường thực sự đi được trên sàn, cách nhau ít nhất
  0,22 giây và dùng ba biến thể mỗi bề mặt. Âm bùn và nước theo trạng thái của
  Foxy. `HubTerrain` cung cấp vùng cỏ và đá. Với sàn có một vật liệu, gán group
  `footstep_wood`, `footstep_stone` hoặc `footstep_grass` trên thân va chạm.
  Nền mặc định dùng tiếng cát. Foxy cũng phát cue tiếp đất và dẫm vào nước.
- Các state của quái có thể gán `enter_sound` trong Inspector để đánh dấu lúc
  thức dậy hoặc chuẩn bị tấn công. `alert_sound` phát khi quái mới bắt được mục
  tiêu. Cue trúng đòn và chết nằm ở `EnemyBase`. Cua phát tiếng kẹp lúc mở
  hitbox; cua ẩn sĩ, bộ xương san hô, thùng, dây leo, đom đóm và nấm có cue
  theo lúc lao, bắn hoặc xả đòn.
- Landing, Main Menu, save slots, pause menu, inventory và World Map dùng cue
  UI qua `AudioManager.play_menu_cue()`. World Map có tiếng giấy riêng lúc mở
  và đóng.
- Silas, Master Tortuga, Mushroom và Blubberbeard phát cue theo nhân vật của
  dòng thoại Dialogic. Trong phần hướng dẫn, lời thoại của Pico và Foxy đều phát
  tiếng gõ khi hiện từng chữ, kể cả đoạn Foxy chưa mở mắt.
- Potion phát tiếng uống sau khi trừ một chai. Gắn hoặc đổi slot potion, gắn
  charm và đổi vũ khí có cue riêng sau khi thay đổi thành công.
- `DestructibleProp.sound_material` chọn cặp cue va chạm và vỡ theo gỗ, đá,
  san hô hoặc vỏ sò, cây lá và kim loại. Đòn kết liễu vật thể phát cue vỡ.
- `GameManager` phát cue rời cảnh với fade-out và cue đến cảnh với fade-in.
  Campfire phát tiếng than và lửa ở gần Foxy, tăng theo cường độ hình ảnh,
  cùng cue riêng khi hoàn thành nghỉ.
- Đòn cuối mở rương phát tiếng gỗ vỡ và bản lề. Cue nhặt đồ phát khi thực sự
  nhận được ít nhất một vật phẩm. Các đồng xu nhận liên tiếp dùng chung giới hạn
  160 ms. Bùa và bản vẽ có hoạt cảnh nhận đồ vẫn dùng âm riêng của hoạt cảnh.
- Silas phát hai cue riêng sau khi mua hoặc bán thành công. Tortuga phát tiếng
  búa khi chế tạo xong hoặc hiện lượt Forge, rồi phát tiếng xác nhận khi áp dụng
  lựa chọn. Dùng `AudioManager.bind_blocked_press()` cho nút cần tiếng từ chối
  khi bấm chuột lúc nút bị khóa, như nút giao dịch, rèn hoặc sửa bảng nhiệm vụ.
- Cần gạt phát âm khi thao tác được chấp nhận. Sàn gỗ phát tiếng khi dừng tại
  điểm đến. Triều dâng, quái trồi lên, cổng đá và bàn thờ trồi lên có cue
  theo sự kiện. Tải lại trạng thái rương hoặc cổng dùng đường phục hồi riêng.

## Nguồn asset

Các file sau được tạo với **ElevenLabs Sound Effects v3** trên gói Free, sau đó
cắt khoảng lặng, chuyển mono và chuẩn hóa mức đỉnh cho bản thử trong Godot.

- `combat/foxy_hurt.wav` và `combat/enemy_hit.wav`
- `foley/foot_{sand,grass,stone,wood,mud,water}_{1,2,3}.wav`. Mỗi bề mặt có hai
  take độc lập và một biến thể phối từ hai take.
- `dialogue/pico_1.wav`, `dialogue/pico_2.wav`, `dialogue/silas_1.wav` và
  `dialogue/silas_2.wav`

Bản build phi thương mại có sử dụng các SFX tạo từ gói Free cần ghi công
**elevenlabs.io**. Bản thương mại cần các bản thu có quyền sử dụng tương ứng.
[ElevenCreative Terms](https://elevenlabs.io/creative-terms) ·
[ElevenLabs Terms of Service](https://elevenlabs.io/terms)

Các cue sau phối từ nguồn CC0 1.0, đã cắt và chuyển sang WAV mono.

- Âm lưỡi vũ khí dùng cả hai bộ thu. RPG Audio cũng cung cấp âm thanh cho
  bản lề rương, cần gạt, sàn cập bến và vật phẩm.
  [Swishes Sound Pack của artisticdude](https://opengameart.org/content/swishes-sound-pack) ·
  [RPG Audio của Kenney](https://kenney.nl/assets/rpg-audio)
- Âm tiếp đất và lớp trầm trong đòn mạnh.
  [Jump Landing Sound của MentalSanityOff](https://opengameart.org/content/jump-landing-sound)
- Âm triều dâng.
  [Water Waves của transitking](https://opengameart.org/content/water-waves)
- Âm Foxy xuống nước và quái xuất hiện trong nước.
  [Ocean splash của Thimras](https://opengameart.org/content/ocean-splash)
- Âm cổng đá, bàn thờ và lớp đá vỡ của Meteor Staff.
  [Moving Boulder của themightyglider](https://opengameart.org/content/moving-boulder)

Các mẫu sau dùng credit **f(t) SHOW sound library, tạo bằng ElevenLabs qua Media Creator AI**.

| File trong game | Mẫu nguồn từ thư viện |
| --- | --- |
| `foley/coin_pickup.wav`, `ui/shop_buy.wav`, `ui/shop_sell.wav` | `coin_1.wav`, `coin_2.wav`, `coin_3.wav` |
| `ui/forge_hammer.wav`, `ui/forge_applied.wav` | `block_metal_2.wav`, `block_metal_4.wav` |
| `world/prop_stone_hit.wav`, `world/prop_stone_break.wav` | `hit_stone_2.wav`, `rock_crumble_1.wav` |

`ambience/coastal_gulls.wav` được cắt và lọc từ bản thu public domain của
avphillips. [Gull 2 – Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Gull_2.ogg)

`ambience/wreckwake_rain.ogg` phối lớp nền đã lọc của asset cũ với bản thu giọt mưa
rơi vào vũng nước, sau đó cân âm lượng và nối chồng một giây để phát lặp.
[Rain on Puddle của Joseph SARDIN, CC0](https://bigsoundbank.com/rain-on-puddle-s1290.html)
