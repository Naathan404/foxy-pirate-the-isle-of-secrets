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
  phát tiếng chim cách nhau ít nhất 650 ms. Tiếng gõ chữ của khung thoại Pirate
  Dialogue và UI hướng dẫn Pico đều ở −6 dB.
- Audio thuộc autoload, nên có thể phát hết dù item, projectile hoặc VFX gọi nó
  đã bị xóa. SFX đang phát cũng có thể kéo dài sang scene kế tiếp; gọi
  `stop_all_sfx()` trước khi đổi scene nếu muốn cắt toàn bộ.
- Dùng `default_bus_layout.tres` với bốn bus `SFX`, `UI`, `Music` và `Ambience` gửi về `Master`.
  Godot tự nạp file bus mặc định này khi khởi động.
- Tiếng phóng dao và trúng đòn dùng pool của manager. Root `DaggerThrow` giữ
  âm lượng của hai cue, còn `ThrowVFX` xử lý hiệu ứng hình ảnh.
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

- Chỉnh từng tiếng ở tham số `volume_db`. Root `DaggerThrow` có
  `Throw Volume Db` cho tiếng phóng và `Hit Volume Db` cho tiếng trúng mục tiêu.
- Chỉnh cả nhóm ở Audio dock bằng các bus `Master`, `SFX`, `UI`, `Music` và `Ambience`.
- `GameSettings` dùng 40% cho `Ambience` khi chưa có giá trị lưu hoặc khi khôi phục
  cài đặt âm thanh. Bốn bus còn lại mặc định 100%.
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
- Coral Valley phát lần lượt `cay_breeze.ogg`, `treasure_hunter.ogg`, `saltwind_jig.ogg`,
  `coral_valley.ogg`, `coral_smugglers_run.ogg` và `coral_low_tide.ogg`. Giữa hai
  bài có 6–12 giây chỉ nghe sóng và hiệu ứng. Misty Swamp, Smithy Mountain và
  Frostwind Graveyard có nhạc riêng.
- [Raid khó](raid_room.md) dùng `coral_siege.ogg` và tạm ngưng hải âu từ khi
  `RaidStage.started` phát đến khi stage cuối kết thúc. Khi hết giao tranh, phát
  bài khám phá kế tiếp. Nhạc và khoảng lặng của boss luôn được ưu tiên.
- Nhạc chợ đen `silas_black_market.ogg` phát lặp ngay khi vào phòng có group
  `silas_market_music` trên node gốc. Các phòng đang dùng là `room_07`,
  `room_19`, `room_35`, `room_36`, `room_37` và `silas_tent` ở Hub. Nhạc tiếp tục khi nói chuyện
  hoặc mở quầy. Trong phòng vẫn nghe sóng hoặc gió của vùng, còn tiếng hải âu
  và bộ đếm khoảng nghỉ giữa các bài Coral Valley tạm dừng. Khi rời phòng,
  game chuyển mượt về nhạc của nơi đến.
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
- Trận Seraphina (`room_05` của Misty Swamp) đổi nhạc khi vào trận và ở mỗi phase,
  rồi trở lại nhạc đầm lầy lúc boss gục. `SeraphinaMistDirector` gọi
  `AudioManager.set_boss_music()`. Chưa có nhạc riêng nên `SWAMP_BOSS_TRACKS` trong
  `scene_soundscape.gd` đang dùng tạm ba track của Blubberbeard; thay track tại đó.
- Sáu track khám phá Coral Valley có `Loop` tắt để phát tín hiệu kết thúc.
  Nhạc raid, nhạc các khu vực khác, nhạc boss và ambience dùng loop.

## Điểm phát SFX

- Foxy phát dash khi state đã chấp nhận dash. Dagger, Thunderpike và Crescent Cleave
  phát tiếng vung khi đòn bắt đầu. SFX trúng đòn chỉ phát khi đã áp dụng sát thương.
- Dagger có cue riêng cho chém thường và đòn kết combo. Thunderpike có âm đâm và
  âm trúng riêng. Đòn vào vật thể dùng cue của vật liệu, còn bia tập phát thêm
  âm trúng của vũ khí. Meteor Staff có tiếng đá va riêng lúc thiên thạch chạm đất.
- Kỹ năng ném dao găm phát tiếng lúc rời tay. Âm xoay phát lặp theo vị trí lưỡi
  dao và lên tông nhẹ khi quay về. Âm này dừng khi dao biến mất hoặc được bắt.
  Tiếng bắt dao chỉ phát khi dao về tới Foxy. Trúng quái hoặc bia tập và gây sát
  thương ở lượt đi hay lượt về sẽ phát cue riêng ở −8 dB trước hệ số lực đánh.
  Cue xác nhận trúng mục tiêu nghe rõ ở mọi khoảng cách ném và phát tối đa một lần
  mỗi 75 ms cho mỗi dao. Tiếng dao chạm tường hoặc vật phá được phát tại vị trí va chạm.
- Bước chân chạy theo quãng đường thực sự đi được trên sàn, cách nhau ít nhất
  0,22 giây. Mỗi bề mặt có ba biến thể và cao độ thay đổi theo từng bước
  (0,97–1,04 lần). Bước trên cát phát ở −17 dB, các mặt sàn khác ở −14 dB.
  Âm bùn và nước theo trạng thái của Foxy. `HubTerrain` cung cấp vùng cỏ và đá.
  Với sàn có một vật liệu, gán group
  `footstep_wood`, `footstep_stone` hoặc `footstep_grass` trên thân va chạm.
  Bốn lối đi chung trong `world/biomes/base/`, cầu ở Hub và sàn di động dùng
  `footstep_wood`. Nền mặc định dùng tiếng cát. Foxy cũng phát cue tiếp đất và dẫm vào nước.
- Các state của quái có thể gán `enter_sound` trong Inspector để đánh dấu lúc
  thức dậy hoặc chuẩn bị tấn công. `alert_sound` phát khi quái mới bắt được mục
  tiêu. Cue trúng đòn và chết nằm ở `EnemyBase`. `death_sound` có thể gán theo scene;
  mặc định dùng `death_cue.wav`. Bảy nhóm địch thường dùng cue chết riêng:
  cua vỡ giáp, cua ẩn sĩ vỡ vỏ nặng, thùng vỡ gỗ, hài cốt rơi xương, nấm vỡ mềm,
  dây leo đứt và đom đóm tắt cánh. Các biến thể elite kế thừa cue của nhóm.
  Trứng nấm dùng `egg_crack.wav` khi bị phá. Tiếng chết chỉ phát một lần qua
  `die()`, tại vị trí địch, trên bus SFX; không đổi âm thanh boss.
- Cua đập đất khi mở hitbox. Trứng có tiếng lúc phóng ra, chạm đất, nứt trước
  khi nở, vỡ do bị đánh và nở thành cua. Cua ẩn sĩ hít vào theo thời gian lấy
  đà, sau đó có tiếng lao và va chạm. Cột thu lôi báo trước đợt sét.
- Hài cốt San Hô dùng `coral_gunshot.wav` ngay lúc đạn rời nòng: một tiếng cho
  chùm đạn cùng lúc, từng tiếng cho loạt bắn nối tiếp. Bản elite dùng cùng tiếng
  súng khi bắn thường hoặc phóng đạn độc. `coral_sleep.wav` phát một lần lúc
  bắt đầu cuộn xương để ngủ hồi sức (`EliteCoralRevive`, phase CURL), không phát
  tiếng chết ở lần mất máu này. Hồi sinh xong vẫn dùng `bone_rattle.wav`.
- Thùng bắn đạn và xả mực, bộ xương hồi sinh hoặc thả độc. Dây leo
  phát tiếng trồi lên, phun nọc và nọc chạm đất. Đom đóm và nấm giữ cue riêng.
- Ở phòng 08, `BlubberbeardFeedback` nhận sự kiện từ boss và từng kỹ năng.
  Tiếng gầm, trúng đòn, xích và neo, xoáy, gai, khóa mục tiêu, bay lên và đáp
  xuống, phóng thùng và nổ, nọc độc, sấm, choáng và gục bám theo diễn biến trận.
- `CharmRegistry` đăng ký `charm_audio.gd` sau khi trang bị. Khi thêm bùa, khai
  báo ID và âm phù hợp trong `CUES`. Bùa chủ động phát khi kích hoạt thành công,
  bùa bị động phát khi hiệu ứng xảy ra, nhận tài nguyên hoặc tăng cộng dồn
  (tối đa một lần mỗi 180 ms cho mỗi ID). Sea Phantom phát lúc phóng và trúng.
  Ba bùa chỉ số trong `STAT_CHARMS` phát lúc người chơi gắn bùa trong túi.
- HUD phát cùng một âm hoàn thành cho nhiệm vụ truyện, nhiệm vụ trên bảng
  và mục tiêu hướng dẫn. Trong hướng dẫn, âm phát cùng dấu hoàn thành trên
  bảng mục tiêu khi người chơi trở lại phần điều khiển.
  Vòng thuốc có ba âm mở, chuyển ô và đóng. Trong túi, đổi trang, lọc, chọn,
  kéo thả và thao tác với vật phẩm dùng bus UI để vẫn nghe được khi tạm dừng.
- Landing, Main Menu, save slots, pause menu, inventory và World Map dùng cue
  UI qua `AudioManager.play_menu_cue()`. World Map có tiếng giấy riêng lúc mở
  và đóng.
- Silas, Master Tortuga, Mushroom và Blubberbeard phát cue theo nhân vật của
  dòng thoại Dialogic. Trong phần hướng dẫn, lời thoại của Pico và Foxy đều phát
  tiếng gõ khi hiện từng chữ, kể cả đoạn Foxy chưa mở mắt.
- Potion phát tiếng uống sau khi trừ một chai. Gắn hoặc đổi slot potion, gắn
  charm và đổi vũ khí có cue riêng sau khi thay đổi thành công.
- `DestructibleProp.sound_material` chọn cặp cue va chạm và vỡ theo gỗ, đá,
  san hô hoặc vỏ sò, cây lá, dừa và kim loại. Dừa dùng `PALM` để tách tiếng đổ
  khỏi tiếng vỡ thùng gỗ. Đòn kết liễu vật thể phát cue vỡ.
- `GameManager` phát cue rời cảnh với fade-out và cue đến cảnh với fade-in.
  Lửa trại phát tiếng củi cháy ở gần Foxy. Khi chọn nghỉ hoặc nghỉ và lưu,
  lửa phát thêm tiếng củi nổ ngắn rồi cháy rõ hơn trong lúc nghỉ. Cả hai lớp
  âm dùng bus `Ambience` và tiếp tục khi game tạm dừng vì menu lửa trại.
- Đòn cuối mở rương phát tiếng gỗ vỡ và bản lề. Tiếng nhặt đồ có hai nốt ngắn,
  sáng và được lọc bớt dải cao, với mức phát −11 dB. Trong phần thu thập nguyên liệu,
  Pico báo số lượng còn thiếu bằng chữ để tránh phát thêm tiếng chim cùng lúc.
  `AudioManager` chỉ phát tối đa một lần mỗi 100 ms
  khi nhiều món được nhận cùng lúc. Số lượng và thông báo nhặt đồ vẫn cập nhật
  theo từng món nhận thành công. Đồng xu có âm riêng đã giảm dải cao, mức
  phát −13 dB và giới hạn 160 ms. Bùa và bản vẽ có hoạt cảnh nhận đồ vẫn dùng
  âm riêng của hoạt cảnh.
- Silas, Tortuga và Croak dùng chung âm mở và đóng cửa hàng. Silas phát hai
  cue riêng sau khi mua hoặc bán thành công. Tiếng búa nền của Tortuga theo
  nhịp hoạt ảnh và vị trí lò. Trong cửa hàng, chế tạo xong có ba nhát búa,
  hiện lượt cường hóa có một nhát búa, rồi phát tiếng xác nhận khi áp dụng
  lựa chọn. Dùng `AudioManager.bind_blocked_press()` cho nút cần tiếng từ chối
  khi bấm chuột lúc nút bị khóa, như nút giao dịch, rèn hoặc sửa bảng nhiệm vụ.
- Cần gạt phát âm khi thao tác được chấp nhận. Tiếng sàn gỗ di chuyển lặp trên
  `AudioStreamPlayer3D` của sàn, dừng khi sàn đứng yên. Cập bến có cue riêng. Triều dâng, quái trồi lên, cổng đá và bàn thờ trồi lên có cue
  theo sự kiện. Tải lại trạng thái rương hoặc cổng dùng đường phục hồi riêng.

## Nguồn asset

### Tiếng nhặt đồ, lửa trại và dao găm xoay

- `item_pickup.wav` dùng `Item Pickup.mp3` của Joth, đã cắt ngắn, tăng tốc,
  lọc bớt dải cao và cân âm lượng.
  [7 Assorted Sound Effects (Menu, Level Up) · CC0](https://opengameart.org/content/7-assorted-sound-effects-menu-level-up)
- `campfire_crackle.ogg` dùng bản thu củi cháy `fire.wav` của PagDev, đã biên tập
  điểm nối để phát lặp. [Fireplace Sound loop · CC0](https://opengameart.org/content/fireplace-sound-loop)
- `campfire_kindling.wav` dùng một đoạn ngắn từ `fire-1.wav` của AntumDeluge.
  [Fire Crackling · CC0](https://opengameart.org/content/fire-crackling)
- `dagger_skill.wav`, `dagger_spin.wav` và `dagger_catch.wav` được phối từ các lớp âm
  tổng hợp. `dagger_spin.wav` dùng loop Forward để phát đủ cả lượt đi và lượt về.
- `dagger_throw_hit.wav` phối tiếng chém `dagger_contact.wav`, phần đầu của
  `dagger_finisher_hit.wav` và một lớp va trầm ngắn.

### Nhạc chợ đen của Silas

`silas_black_market.ogg` là bản phối không lời mới ở 96 BPM, sử dụng tiếng
dây gảy, sáo hơi, tiếng dây trầm kéo và bộ gõ nhẹ. Các lớp âm được tổng hợp
cho game và phần đuôi vang được nối vào đầu để phát lặp. File dùng Ogg Vorbis
stereo 32 kHz.

### Bản phối Coral Valley

`cay_breeze.ogg` (108 BPM, trống thép và sáo) và `saltwind_jig.ogg` (127 BPM,
âm sắc đàn phong cầm) là hai giai điệu mới. Cả hai dùng nhịp đảo phách, dây
gảy, marimba và bộ gõ tổng hợp. Nhạc lưu dưới dạng Ogg Vorbis stereo 32 kHz.

Các bản sau dùng nguồn CC0, đã cân âm lượng và chuyển định dạng. Bản raid và
phase 1 được biên tập điểm nối để phát lặp.

| File | Nguồn |
| --- | --- |
| `treasure_hunter.ogg` | [Treasure Hunter – TAD](https://opengameart.org/content/treasure-hunter) |
| `coral_siege.ogg` | [Pirate Indenture – Eldritch Grim](https://opengameart.org/content/pirate-indenture) |
| `blubberbeard.ogg` | [The Final Battle – skrjablin](https://opengameart.org/content/the-final-battle) |
| `blubberbeard_storm.ogg` | [Determined Pursuit – Emma_MA](https://opengameart.org/content/determined-pursuit-epic-orchestra-loop) |
| `blubberbeard_tempest.ogg` | [Epic Boss Battle – Juhani Junkala / SubspaceAudio](https://opengameart.org/content/boss-battle-music) |

Âm bước trên gỗ, vật liệu, búa, UI, đòn kết combo, quái và bùa kết hợp âm
tổng hợp, lớp âm nước và xích có sẵn với các mẫu CC0 của Kenney từ
[Impact Sounds](https://kenney.nl/assets/impact-sounds),
[RPG Audio](https://kenney.nl/assets/rpg-audio) và
[Interface Sounds](https://kenney.nl/assets/interface-sounds).
Các hiệu ứng ngắn mới dùng WAV mono 32 kHz với QOA khi import. Lửa trại và
tiếng sàn chuyển động dùng Ogg Vorbis lặp.

### Các mẫu khác

Các file sau được tạo với **ElevenLabs Sound Effects v3** trên gói Free, sau đó
cắt khoảng lặng, chuyển mono và chuẩn hóa mức đỉnh cho bản thử trong Godot.

- `combat/foxy_hurt.wav` và `combat/enemy_hit.wav`
- `foley/foot_{sand,grass,stone,mud,water}_{1,2,3}.wav`. Mỗi bề mặt có hai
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
| `ui/forge_applied.wav` | `block_metal_2.wav`, `block_metal_4.wav` |
| `world/prop_stone_hit.wav`, `world/prop_stone_break.wav` | `hit_stone_2.wav`, `rock_crumble_1.wav` |

`ambience/coastal_gulls.wav` được cắt và lọc từ bản thu public domain của
avphillips. [Gull 2 – Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Gull_2.ogg)

`ambience/wreckwake_rain.ogg` phối lớp nền đã lọc của asset cũ với bản thu giọt mưa
rơi vào vũng nước, sau đó cân âm lượng và nối chồng một giây để phát lặp.
[Rain on Puddle của Joseph SARDIN, CC0](https://bigsoundbank.com/rain-on-puddle-s1290.html)

### Âm thanh địch thường

Bảy file `assets/audio/enemies/*_death.wav`, `coral_gunshot.wav` và
`coral_sleep.wav` là âm tổng hợp, không dùng bản thu bên thứ ba. Tạo lại bằng
`python tools/audio/make_enemy_sounds.py` (cần NumPy). Nguồn mono PCM 16-bit
32 kHz, dài 0,40–0,82 giây, import QOA, không lặp. Cân âm lượng chết qua
`EnemyBase.DEATH_VOLUME_DB`, tiếng súng qua `CoralSkeleton.SHOT_VOLUME_DB`,
và tiếng ngủ qua `EliteCoralRevive.SLEEP_VOLUME_DB`.
