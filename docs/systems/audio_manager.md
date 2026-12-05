# AudioManager — ghi chú triển khai


## Cơ chế phát

- Tạo sẵn ba pool: 12 tiếng SFX thường, 16 tiếng SFX 3D và 4 tiếng UI.
- Ưu tiên slot rảnh; khi pool đầy, thay một tiếng theo thứ tự vòng tròn.
  Không tạo thêm node mỗi lần gọi và không xếp hàng tiếng để phát trễ.
- Tiếng phát hết tự nhả tham chiếu stream; node được giữ lại để tái sử dụng.
- SFX gameplay tạm dừng cùng SceneTree khi mở inventory. Lệnh phát SFX mới
  trong lúc pause bị bỏ qua. Tiếng UI vẫn phát và kết thúc bình thường.
- Cue thoại có một player riêng trên bus `UI`. Câu mới thay cue cũ để tránh
  chồng tiếng khi người chơi bấm qua hội thoại nhanh. Pico dùng mức riêng và
  chỉ có thể phát lại sau 650 ms. Câu được bỏ qua sẽ dừng tiếng hiện tại.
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
- Arena Blubberbeard tắt nhạc khi bước vào phần thoại mở màn. Mỗi phase có
  track chiến đấu riêng. Phase 3 tắt nhạc lúc cắt cảnh bắt đầu và vào track
  mới khi cơn bão lộ diện. Nhạc dừng lúc boss gục, rồi phát cue chiến thắng
  khi rương xuất hiện. Ambience bờ biển vẫn phát trong trận.
- Ba track khám phá Coral Valley có `Loop` tắt để phát tín hiệu kết thúc.
  Nhạc các khu vực khác, nhạc boss và ambience dùng loop. SFX và UI phát one-shot.

## Điểm phát SFX

- Foxy phát dash khi state đã chấp nhận dash. Dagger, Harpoon và Crescent Cleave
  phát tiếng vung khi đòn bắt đầu. SFX trúng đòn chỉ phát khi đã áp dụng sát thương.
- Dagger có cue riêng cho chém thường, đòn kết combo và phóng dao. Harpoon,
  Bow và Shotgun có tiếng riêng lúc tung skill.
- Bước chân chạy theo quãng đường thực sự đi được trên sàn, cách nhau ít nhất
  0,30 giây và dùng ba biến thể mỗi bề mặt. HUB lấy tiếng cỏ hoặc đá từ vùng
  nền của `HubTerrain`. Nước và bùn lấy từ trạng thái nhân vật, gỗ từ group
  `footstep_wood` trên collider, còn nền mặc định dùng tiếng cát.
- Các state của quái có thể gán `enter_sound` trong Inspector để đánh dấu lúc
  thức dậy hoặc chuẩn bị tấn công. `alert_sound` phát khi quái mới bắt được mục
  tiêu. Cue trúng đòn và chết nằm ở `EnemyBase`. Cua phát tiếng kẹp lúc mở
  hitbox; cua ẩn sĩ, bộ xương san hô, thùng, dây leo, đom đóm và nấm có cue
  theo lúc lao, bắn hoặc xả đòn.
- Landing, Main Menu, save slots, pause menu, inventory và World Map dùng cue
  UI qua `AudioManager.play_menu_cue()`. World Map có tiếng giấy riêng lúc mở
  và đóng.
- Pico phát cue khi bắt đầu hiện câu hoặc lời nhắc. Silas, Master Tortuga,
  Mushroom và Blubberbeard phát cue theo nhân vật của dòng thoại Dialogic.
- Potion phát tiếng uống sau khi trừ một chai. Gắn hoặc đổi slot potion, gắn
  charm và đổi vũ khí có cue riêng sau khi thay đổi thành công.
- `DestructibleProp.sound_material` chọn cặp cue va chạm và vỡ theo gỗ, đá,
  san hô hoặc vỏ sò, cây lá và kim loại. Đòn kết liễu vật thể phát cue vỡ.
- `GameManager` phát cue rời cảnh với fade-out và cue đến cảnh với fade-in.
  Campfire phát tiếng than và lửa ở gần Foxy, tăng theo cường độ hình ảnh,
  cùng cue riêng khi hoàn thành nghỉ.

## Nguồn asset

Các file sau được tạo với **ElevenLabs Sound Effects v3** trên gói Free, sau đó
cắt khoảng lặng, chuyển mono và chuẩn hóa mức đỉnh cho bản thử trong Godot.

- `combat/cutlass.wav`, `combat/foxy_hurt.wav`, `combat/enemy_hit.wav`
- `foley/foot_mud_1.wav`, `foley/foot_mud_2.wav`, `foley/foot_mud_3.wav`
- `dialogue/pico_1.wav`, `dialogue/pico_2.wav`, `dialogue/silas_1.wav` và
  `dialogue/silas_2.wav`

Nhạc, ambience và các SFX mới còn lại được sáng tác hoặc tổng hợp cục bộ cho
Foxy. Bản build dùng các SFX trên gói Free phải tuân theo điều khoản phi thương
mại và ghi công ElevenLabs. Kiểm tra quyền sử dụng hoặc thay các SFX đó trước
khi dùng cho bản thương mại.
[ElevenCreative Terms](https://elevenlabs.io/creative-terms) ·
[ElevenLabs Terms of Service](https://elevenlabs.io/terms)
