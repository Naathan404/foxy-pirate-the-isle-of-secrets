# Sét, khe xỉ, mạch nước phun, thời tiết và bè

Hệ hazard có báo trước dùng cho các vùng thời tiết của Coral Valley (`room_25`–`room_34`) và
các phòng phía nam `17`, `18`, `21`, `22`.
Code nằm ở `world/gimmick/storm/`, `world/effects/weather/` và `world/gimmick/raid/raft_landing.gd`.

## Luật chơi

- Mỗi cú đánh hiện **vòng báo trên đất** trong `telegraph_seconds`, rồi giáng xuống. Vòng là
  toàn bộ vùng trúng; đi hoặc dash ra khỏi vòng trước khi nó đầy là né được. Dash của Foxy
  không có khung bất tử.
- Cú đánh **không chọn phe**: Foxy và mọi quái trong vòng đều trúng (boss thì không). Người chơi
  dùng nó làm vũ khí bằng cách dụ quái vào vòng.
- Quái trúng bị choáng qua đường `request_state(&"hit")` như sóng thủy triều, nên kháng của
  từng quái vẫn áp dụng. Elite chỉ nhận `elite_damage_ratio` sát thương.
- Foxy trúng dùng phản ứng trúng đòn sẵn có, bị đẩy ra xa tâm vòng theo
  `player_knockback_multiplier` (0 trên sàn bè để không bị hất xuống biển).
- Thùng hàng (`CargoProp`) trong vòng vỡ ra (`breaks_cargo`). Rương và prop khác không bị phá.
- `StormDirector.stop()` thu hồi mọi vòng chưa giáng, nên không có cú đánh nào rơi sau khi
  trận đã xong.

## Thành phần

| Thành phần | File | Vai trò |
| --- | --- | --- |
| `StormStrikeProfile` | `storm_strike_profile.gd` | Hình dạng (sét / khe xỉ), thời gian báo, bán kính, sát thương, choáng, tia phụ, màu, âm |
| `StormStrike` | `storm_strike.gd` | Một cú đánh: vòng báo, tia/cột lửa, đèn chớp, sát thương, vết cháy. Tự giải phóng |
| `WaterGeyserVfx` | `water_geyser_vfx.gd` | Toàn bộ hình ảnh khi `look = WATER_GEYSER`; `StormStrike` giữ thời gian và sát thương |
| `StormDirector` | `storm_director.gd` | Lịch đánh của phòng (xem bên dưới) |
| `LightningRod` | `lightning_rod.tscn` | Cột thu lôi; quả cầu và đèn sáng dần trong lúc báo |
| `RoomWeather` | `world/effects/weather/*.tscn` | Lớp phủ màn hình dưới HUD, hạt mưa/tàn lửa đi theo Foxy, chớp mặt trời khi có cú đánh |
| `RaftLanding` | `world/gimmick/raid/raft_landing.gd` | Dàn dựng Raid: đợt N cập bờ bằng bè của nó trong lúc rung báo |

Profile dùng chung trong `world/gimmick/storm/profiles/`:

| Profile | Dùng ở | Ghi chú |
| --- | --- | --- |
| `storm_lightning` | `27`, `30`, `31` | Vòng 1,9 m, báo 1,15 s |
| `rod_lightning` | `27` (mở màn), `28` | Vòng 3,4 m, báo 2,2 s, **tia phụ** sang tối đa 3 quái trong 6,5 m (75% sát thương, không bao giờ nhảy sang Foxy) |
| `raft_lightning` | `29` | Vòng 1,4 m cho sàn bè 4,4 × 3,2 m, không đẩy lùi |
| `blubberbeard_lightning` | `08` | Boss phase 2–3, vòng 2 m, báo 1,2 s; do `BlubberbeardStormDirector` bật |
| `blubberbeard_quake_geyser` | `08` | Địa Chấn Thủy Triều của boss, vòng 1,45 m |
| `slag_vent` | `34` | Cột lửa xỉ, vòng 1,6 m, báo 1,3 s |
| `water_geyser` | `14`, `18`, `25` | Mạch nước phun, vòng 1,7 m, báo 1,3 s, sát thương nhẹ (0,5), hất mạnh |
| `water_geyser_narrow` | `06`, `15`, `17` | Như trên, báo 1,2 s, không đẩy lùi vì doi cát hẹp |

Profile bật `part_of_pattern` là một điểm trong chiêu nhiều điểm của boss: không đèn,
không rung hay chớp màn hình riêng, cột nước bỏ tia phụ và cao hơn. Sét đánh
trúng vật trong nhóm `lightning_target` sẽ gọi `struck_by_lightning()` (thùng thuốc súng).

## Hình ảnh mạch nước phun

1. **Báo trước:** vòng viền mực bằng đúng vùng trúng; nước trào từ miệng khe ra đầy vòng khi
   hết giờ, bọt khí sủi nhanh dần, khe phụt bọt trắng ở 30% cuối (`geyser_ground.gdshader`).
2. **Phun:** một cột chính và hai tia phụ viền mực, đầu bọt phồng (`geyser_column.gdshader`),
   vương miện nước ở chân (dùng lại `tide_splash.gdshader`), hạt nước và bụi nước.
3. **Tan:** cột sụp và rách lỗ, nước rơi lại, hai vòng sóng lan và vũng ướt viền bọt mờ dần
   trong `scorch_seconds`.

Màu lấy từ profile (`telegraph_color`, `glow_color`, `core_color`, `scorch_color`); kích thước
cột, số hạt và thời lượng là hằng số trong `water_geyser_vfx.gd`.

## StormDirector

| Chế độ (`targeting`) | Cách chọn chỗ | Phòng |
| --- | --- | --- |
| `AROUND_PLAYER` | Cú đầu đón đầu hướng chạy của Foxy (`lead_fraction`; 0 là ngay dưới chân), các cú sau rải quanh trong `scatter_radius_meters`, cách nhau `min_separation_meters`. Chỉ đặt trên nền đi được | `06`, `14`, `17`, `21`, `27`, `29`, `30`, `31` |
| `RODS` | Mỗi lượt một cột khác cột trước | `22`, `28` |
| `PATTERN` | Mỗi nhóm `Marker3D` trong `pattern_groups` phun cùng lúc, lần lượt theo thứ tự | `15`, `18`, `25`, `34` |

Tùy chọn:

- `stage`: chỉ chạy trong lúc stage Raid/phục kích đánh; tắt khi dọn xong.
- `first_wave`: cùng với `stage`, bão chỉ bắt đầu từ đợt này (`22`: đợt 3). Mặc định 1.
- `only_while_travelling`: chỉ đánh khi bệ/bè đang chạy (`29`). Cú đánh rơi trên boong được gắn
  vào bè nên vòng trôi theo bè.
- `strikes_by_wave`, `interval_by_wave`: bão dày dần theo số thứ tự đợt của `stage` (`31`).
- `opening_rod` + `opening_profile`: cú đánh mở màn vào một cột khi Foxy tới gần
  (`opening_trigger_meters`), để dạy luật trước khi bão thường bắt đầu (`27`).
- Lịch dừng khi gameplay bị khóa (hội thoại, chuyển cảnh) và khi tree pause.

## Thời tiết

| Preset | Phòng | Nội dung |
| --- | --- | --- |
| `drizzle_weather` | `25`, `26`, `27` | Vignette nhẹ, mưa thưa, chớp xa hiếm |
| `storm_weather` | `21`, `22`, `28`–`31` | Vignette nặng, bầu trời đè phía trên, mưa dày, gợn mưa trên đất |
| `ember_weather` | `32`–`34` | Viền tối ấm, khói than bốc từ dưới, tàn lửa bay lên, tro rơi |

Mưa và tàn lửa là hạt 3D trong thế giới; lớp phủ màn hình không vẽ vệt mưa. Gán `storm` để
mỗi cú đánh làm chớp lớp phủ và mặt trời của phòng (`sun_flash_multiplier`). Môi trường, nắng,
màu nước và grade của từng vùng được chỉnh trực tiếp trong scene phòng.

## Bè

Bè là `MovingPlatform` với mặt bệ `wooden_deck.tscn`; lan can và cổng bến theo
[luật cho bệ di chuyển](../world/coral_valley_layout.md#luật-cho-bệ-di-chuyển).

- `29`: một bè, route 2 marker đi thẳng. Hai bến là marker 0 và 1; cần trên boong (`ADVANCE_ROUTE` 1)
  chở qua bên kia, cần ở bến (`CALL_ROUTE_MARKER`) gọi bè về bến đó, từ chối nếu bè đang chạy
  hoặc đã ở đó.
- `26`: hai bè hai điểm dừng (`Start` ở bến, `End` giữa biển). Hai `End` sát nhau nên hai bè ghép
  thành cầu. Mỗi bè có cần trên boong (`TOGGLE`).
- `25`: bè không va chạm, chỉ để dàn dựng `RaftLanding`.

`MovingPlatform.request_route_marker(index)` và `PlatformLever.DestinationMode.CALL_ROUTE_MARKER`
được thêm cho việc gọi bè; giá trị enum cũ giữ nguyên.

## Âm thanh và art

Phòng có sét luôn âm u: `21` và `22` dùng môi trường, nắng, màu biển, bóng mây, grade, mưa bão
và `RoomDarkness` theo `30` và `28` (`22` giữ biển đỏ, làm sẫm).

`assets/audio/world/thunder_crack.wav`, `slag_burst.wav` và `water_geyser.wav` được tổng hợp bằng numpy (tiếng
nổ, tiếng ầm, tiếng phun); thay bằng âm thật khi có. Sprite cột thu lôi, bè, song sắt, cột xích
và cờ hải tặc vẽ bằng PIL theo nét mực của game; vết sét trên nền là lớp `fulgurites` của
`bake_ground.py`.

## Kiểm tra

Đã chạy bằng harness tạm trong `.godot/` (Godot 4.7.2, cửa sổ 1280×720) cho từng phòng: sét mở
màn ở `27`, sét cột và tia phụ ở `28`, chuyến bè ở `29`, thùng vỡ dần ở `30`, leo thang ở `31`,
bè đổ bộ ở `25`, ghép bè ở `26`, khe xỉ ở `34`. Vẫn cần chơi tay để chỉnh cảm giác và độ khó.
