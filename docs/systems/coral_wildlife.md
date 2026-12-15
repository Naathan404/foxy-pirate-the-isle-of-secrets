# Chim trang trí ở Coral Valley

`world/effects/wildlife/coral_wildlife.tscn` được gắn trong `base_small_room`,
`base_medium_room` và `base_large_room` của Coral Valley, nên mọi phòng kế thừa đều có.
Chim chỉ để trang trí: không va chạm, không thuộc group gameplay, không lưu trạng thái.

## Phòng nào không có chim

- Phòng có preset `RoomWeather` (giông, mưa phùn có chớp, tro lò rèn).
- Phòng đang có boss.
- Phòng thuộc group `silas_market_music` (chợ đêm của Silas).

## Hải âu (`BeachGull`)

Mỗi lần vào phòng có `gull_flock_chance` để một đàn 2–6 con đậu trên cát, cách Foxy
7,5–15 m. Chúng đứng, mổ thức ăn, quay đầu và nhảy vài bước. Cả đàn bay đi, không quay
lại trong lần ghé đó, khi:

- Foxy đến gần (`player_flee_radius_meters`);
- quái đến gần (`enemy_flee_radius_meters`);
- trận Raid bắt đầu;
- cột nước hoặc hazard của `StormDirector` phun lên.

## Cò (`FlyingStork`)

Lần đầu sau `stork_first_delay_seconds`, sau đó cách nhau `stork_interval_seconds`. Thường
1–3 con; `stork_big_flock_chance` cho một đàn 5–7 con bay hình chữ V.

## Art

Art sĩ xuất Spine 3.8.75, đổi `.skel` thành `.skel38` rồi convert:

```bash
python tools/spine/spine38_to_43.py assets/spine/creatures/Creature_Seagull/seagull.skel38 assets/spine/creatures/Creature_Seagull/seagull.spine-json
python tools/spine/spine38_to_43.py assets/spine/creatures/Creature_Stork/stork.skel38 assets/spine/creatures/Creature_Stork/stork.spine-json
```

Code dùng animation `idle`, `eat_start`, `eat`, `fly_away` (hải âu) và `fly` (cò). Hình hải
âu quay mặt sang phải, cò quay sang trái.
