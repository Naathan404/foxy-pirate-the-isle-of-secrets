# Phòng Raid

Phòng Raid là phòng mà khi Foxy đi vào, cửa ra bị chặn và quái trồi từ dưới đất lên theo
từng đợt có kịch bản. Dọn hết đợt cuối thì cửa mở lại và (tùy chọn) rương thưởng xuất hiện.
Code nằm trong `world/gimmick/raid/`. Phòng Raid của Coral Valley: `room_01` (hai đợt trồi lên ngay trong lúc triều chạy, không thưởng), `room_02` (ba đợt xen kẽ đất và sóng, rương `raid_chest_small.tscn` 5–8 vàng và 1 bình máu nhỏ), `room_10` (Rừng Dừa, 2 đợt, không thưởng), `room_13` (Đền Vực Tím, Raid dễ 3 đợt, thưởng Tide Grapple; biển tím), `room_16` (Xác Tàu Neo, 4 đợt, thưởng Abyssal Whirlpool), `room_18` (hai đảo và phà), `room_22` (Đập Thủy Triều, có cần xả triều). Cả bốn dùng biển đỏ `red_tide` để báo trước "vào là bị nhốt". Phần thưởng là rương `raid_chest.tscn` (8–13 vàng) hoặc rương riêng của phòng; để trống `reward_chest_scene` thì dọn xong chỉ mở cửa (`room_10`).

Misty dùng Raid bị động kiểu Coral ở `room_36` và `room_28` (thắng thì `MistyRaisingBridge.raid` nâng cầu).

## Nhạc khi giao chiến

Bật `RaidStage.intense_music` trên từng stage cần nhạc căng hơn. Tùy chọn này
đang bật ở phòng 16, cả hai đảo phòng 18 và các phòng 22, 25, 28, 31, 33, 34.
`SceneSoundscape` theo dõi `started`, `cleared` và `tree_exiting` của từng stage
trong phòng. Khi có nhiều stage hoạt động, nhạc chỉ đổi lại sau khi stage cuối
kết thúc. Đi qua phòng đã dọn vẫn nghe [nhạc khám phá](audio_manager.md).

## Luồng chơi

1. Foxy vào phòng và đi sâu vào **vùng kích hoạt** của một stage (đứng trong vùng
   `activation_dwell_seconds`, mặc định 0,25 s).
2. Nếu stage có `locks_room`, mọi cửa bị khóa (`BaseRoom.set_exits_locked`) và mọi
   **cổng đá** trồi lên chặn lối ra.
3. Các đợt chạy lần lượt. Mỗi đợt mở đầu bằng rung đất (`lead_in_seconds`). Sau đó từng
   điểm spawn nứt đất, đất phun lên, và quái chui lên từ dưới đất. Đợt sau bắt đầu khi quái
   của đợt trước đã chết hết.
   - Đất **chỉ phun khi có quái trồi lên**. Vết nứt là lời cảnh báo, nên Foxy đứng gần vẫn
     không cản được quái.
   - Chỉ khi có thân Foxy hoặc thân quái đè đúng chỗ, vết nứt mới giữ nguyên và chờ chỗ
     trống. Nếu chờ quá `blocked_hold_seconds` (2 s), vết nứt khép lại không phun, và quái
     nứt đất ở chỗ khác.
4. Hết đợt cuối: stage ghi cờ `stage_id` vào `GameManager.story_flags`, cửa mở lại, cổng
   đá chìm xuống.
5. Khi mọi stage của phòng đã dọn, rương thưởng xuất hiện (nếu có) với màn xuất hiện
   `chest_arrival.gd` (`world/objects/`, nạp bằng `preload`): cột sáng vàng báo chỗ rơi (0,85 s),
   rương lao từ trên xuống, đập đất tung cát và tia vàng, rung và chớp, nảy đàn hồi rồi đứng
   yên trong quầng sáng tới khi được mở. Lúc còn trên không rương không bị đánh và không chắn
   đường. Vào lại phòng đã dọn thì rương đứng sẵn, không diễn lại. Rương boss dùng cùng màn này.

`room_02` bật `BaseRoom.locked_exit_paths_walkable`: khi khóa cửa, biên vẫn bao gồm cầu
tàu, còn cổng đá chặn đường ra và trigger chuyển phòng bị tắt. Người chơi bị sóng đẩy
lên cầu tàu vẫn đi ngược vào đảo được, không bị kẹt giữa cổng đá và biên mới ở bờ đảo.
Mặc định tùy chọn này tắt; chỉ bật khi có cổng vật lý chặn đầy đủ các lối ra.

## Sau khi dọn xong

- `RaidLockdown` hiện thẻ chiến thắng (`victory_title`, mặc định "RAID CLEARED"; để trống thì
  im lặng) kèm chớp vàng, sóng xung và rung.
- `RaidCampfire` (`raid_campfire.gd`): lửa trại là node cố định trong scene, ẩn và tắt tới khi
  mọi stage dọn xong, rồi phòng thành `safe_room`. Phòng mẫu: `room_28`.
  Để bản đồ thế giới hiện icon lửa trại sau khi thắng, đặt `safe_after_flag` của phòng trong
  `world/world_map/world_map.tres` bằng `stage_id` của stage.
- `RaidAftermath` (`raid_aftermath.gd`): đặt vài quái thường vào phòng từ lần dựng phòng sau khi
  thắng. Chúng hồi lại khi rest như quái đặt tay. Dùng `RaidSpawnSpec` (chỉ `scene` và
  `offset_meters`); đặt chỗ theo luật E2–E4 của tài liệu đặt quái.

### Mở rương mới mở cửa (`open_after_chest`)

Bật `open_after_chest` trên `RaidLockdown` thì dọn xong đợt cuối, đá và khóa cửa vẫn giữ cho tới khi
Foxy đập mở rương thưởng. Lúc đó đá mới chìm, `exits_opened` được phát và hiện thẻ "LỐI ĐI ĐÃ MỞ".
Thẻ chiến thắng kèm dòng nhắc mở rương; đổi dòng này bằng `open_subtitle`.

- Mặc định tắt. Mọi Raid của Misty đều bật; Coral giữ kiểu cũ (dọn xong là mở).
- Phòng phải có rương (`reward_scene`) trong vùng Foxy tới được, nếu không sẽ bị nhốt.
- Vào lại phòng đã thắng thì cửa mở sẵn, kể cả khi rương còn đóng.
- Thứ gì cần biết cửa đã mở thì nghe `exits_opened`; `raid_cleared` vẫn phát ngay khi dọn xong quái.

Trạng thái được lưu theo lượt chơi:
- Stage đã dọn thì không đánh lại. Vào lại phòng, rương vẫn ở đó, và rương đã mở thì vẫn mở.
- Thắng stage là cờ `stage_id` (kèm `required_flag` và `saved_with_flags`) được ghi ngay vào
  save của lượt chơi cùng các phòng đã khám phá trên bản đồ, nên thoát game trước khi nghỉ cũng
  không phải đánh lại. Vàng, đồ, rương đã
  mở và điểm hồi sinh vẫn chỉ lưu khi nghỉ ở lửa trại. Lượt New Game chưa nghỉ lần nào thì không
  ghi gì, để save cũ trong slot giữ nguyên.
- Stage nào cần thêm cờ cốt truyện mới đúng mạch thì khai vào `saved_with_flags` (ví dụ
  `room_33` khai `tortuga_cell_met`).
- Foxy chết giữa trận thì hồi sinh ở lửa trại như thường. Stage đó chưa ghi cờ nên lần sau
  đánh lại từ đợt 1.

## Raid chờ một cờ cốt truyện

Gán `RaidStage.required_flag` thì vùng kích hoạt chỉ có tác dụng sau khi cờ đó được đặt (`room_33`:
mở cửa ngục). Cờ ở lại trong save, nên chết giữa trận thì đi vào lại là đánh từ đợt 1. Để trống
thì stage hoạt động như cũ.

## Raid kích hoạt bằng rương

Gán `RaidStage.trigger_chest` (một `TreasureChest` của phòng) thì trận bắt đầu ngay khi
rương bị đập mở; đi vào vùng kích hoạt khi rương còn đóng không có tác dụng. Rương đã mở
thì giữ mở suốt lượt chơi, nên nếu Foxy chết hoặc thoát game giữa trận, vùng kích hoạt
(đặt quanh rương) bắt đầu lại từ đợt 1 khi Foxy quay lại. Đồ rơi từ rương rơi ngay lúc mở,
trong lúc trận diễn ra. Để trống `trigger_chest` thì stage hoạt động như cũ.

Phòng có quái biết ngủ (Coral Skeleton) trong trận khóa cửa nên bật
`RaidGroundSpawner.wake_sleeping_enemies` (mặc định tắt) để quái thức ngay khi trồi lên.

## Đợt tới theo thủy triều

Bật `RaidWave.arrives_on_ebb` và gán `RaidStage.tide` (`FlatTideController` của phòng) thì đợt
đó **chờ nước rút hết** (`FALLING` → `LOW`) mới trồi lên. Khi tới lượt đợt này, stage gọi
`FlatTideController.hurry_next_tide()`: nếu triều đang cạn thì chỉ còn thời gian cảnh báo là
nước dâng; nếu triều đang chạy thì đợt tới cùng lần rút đó. Đợt thường và đợt theo triều ghép
được trong một stage, nên một trận khóa cửa có thể mở bằng sóng rồi tiếp bằng quái từ đất.
Mặc định tắt. Thời gian chờ bằng cảnh báo + dâng + đầy + rút của triều trong phòng, chia cho
`tide_speed_while_fighting`. Khác với `TideWaveDirector`, trận này không đánh lại sau khi nghỉ.
Triều chạy lần lượt (`sequential_zones`) thì làn nào rút trước mang đợt đó tới.
Phòng mẫu: `room_02` (sóng xen đất).

## Nhịp trận

- `RaidWave.enemies_left_to_start`: đợt này được bắt đầu khi quái các đợt trước còn không quá
  chừng đó con, nên đợt mới đang tới lúc Foxy dọn nốt. 0 (mặc định) là chờ chết hết. Đợt cuối
  luôn phải dọn sạch thì mới mở cửa. Đợt theo triều nên để sớm hơn vì còn phải chờ nước.
- `RaidStage.tide_speed_while_fighting`: nhân tốc độ đồng hồ triều (cả thời gian cảnh báo) từ
  lúc trận bắt đầu tới khi dọn xong; mặc định 1. Code: `FlatTideController.cycle_speed`.
- `RaidStage.wave_pause_seconds` và `RaidGroundSpawner.telegraph_seconds` rút ngắn khoảng nghỉ và
  thời gian vết nứt.
- Thông số đang dùng ở Coral Valley: vết nứt 0,7 s, nghỉ giữa đợt tối đa 0,5 s, đợt thường tới
  khi còn 2 quái, đợt elite chờ dọn sạch ([nhịp chiến đấu](../world/coral_valley_layout.md#nhịp-chiến-đấu)).
  Riêng `room_01` triều ×2,2, nghỉ 0,4 s; `room_02` triều ×1,7.

## Thành phần

| Thành phần | File | Trách nhiệm |
| --- | --- | --- |
| `RaidStage` | `raid_stage.gd` | Một khu raid: vùng kích hoạt, danh sách đợt, đếm quái còn sống, ghi cờ khi dọn xong. Phát `started`, `wave_started(n)`, `cleared`. |
| `RaidGroundSpawner` | `raid_ground_spawner.gd` | Chạy một `RaidWave` trên một mặt đất: rung, nứt, trồi lên. Kế thừa `FlatTideEnemySpawner` để dùng lại kiểm tra mặt đất, mép đảo và chồng lấn. |
| `RaidWave` | `raid_wave.gd` | Resource: `intent` (ghi chú thiết kế), `lead_in_seconds`, `spawns`. |
| `RaidSpawnSpec` | `raid_spawn_spec.gd` | Resource cho một con quái: `scene`, `is_elite`, `anchor` (`PLAYER` / `ISLAND_CENTER`), `offset_meters` (x = đông, y = nam), `delay_seconds`. |
| `RaidLockdown` | `raid_lockdown.gd` | Luật của phòng: khóa cửa và dựng cổng khi stage có `locks_room` đang đánh; mở lại khi dọn xong; sinh rương khi mọi stage đã dọn. Phát `raid_cleared` khi dọn xong và `exits_opened` khi cửa mở. `open_after_chest` giữ cửa tới khi rương mở. `start_title` (để trống thì không hiện) là thẻ cảnh báo lúc cửa đóng. |
| `RaidBoulderGate` | `raid_boulder_gate.tscn` | Ba tảng đá trồi lên/chìm xuống, kèm khối chặn (layer World). Đặt ở chỗ cầu tàu gặp đảo. |
| `GroundBurstEffect` | `ground_burst_effect.tscn` | Hiệu ứng nứt đất (shader `ground_crack.gdshader`), sỏi nảy, đất phun, vòng sóng. Gán vào `spawn_effect_scene` của spawner. |

Gimmick riêng của một phòng (như cần gạt và platform của room_18 trong
`world/gimmick/island_raid/`) chỉ nghe signal của `RaidStage` / `RaidLockdown`. Không viết
lại logic khóa cửa hay rương trong gimmick riêng.

Hai gimmick dùng chung nghe stage theo cách đó (chi tiết ở
[storm_hazards.md](storm_hazards.md)):

- `RaftLanding` (`world/gimmick/raid/raft_landing.gd`): đợt N cập bờ bằng bè của nó trong lúc
  rung báo; đặt `lead_in_seconds` dài hơn thời gian bè chạy vào (`room_25`).
- `StormDirector.stage`: sét, cột thu lôi hoặc khe xỉ chỉ chạy trong lúc stage đánh và thu hồi
  ngay khi dọn xong; `strikes_by_wave` / `interval_by_wave` cho bão dày dần theo đợt
  (`room_28`, `room_30`, `room_31`, `room_34`).

## Cấu trúc scene

```
Room (BaseRoom)
├── RaidGate…        RaidBoulderGate, mỗi cửa đang mở một cái, đặt ở mép đảo chỗ cầu tàu
└── Raid             Node3D
    ├── Stage        RaidStage (+ EntryArea: Area3D, layer 0, mask 2 + CollisionShape3D)
    ├── Spawner      RaidGroundSpawner, đặt ở tâm đảo, spawn_ground = StaticBody3D của nền
    └── Lockdown     RaidLockdown: room = .., stages = [Stage], gates = [RaidGate…]
```

Phòng nhiều đảo thì mỗi đảo một cặp Stage và Spawner, tất cả cho vào `Lockdown.stages`.
Đặt `locks_room = false` cho stage chỉ tới được từ bên trong khu đã dọn (ví dụ đảo phía xa
của room_18).

Thông số nên dùng cho Coral Valley:
- Spawner: `minimum_spacing = 3.5`, `minimum_player_distance = 4`, và `spawn_extents_meters`
  bằng kích thước đảo.
- Vùng kích hoạt: phủ đảo, nhưng mép phía cửa lùi vào trong khoảng 7 m tính từ cầu tàu, để
  trận đánh chỉ bắt đầu khi Foxy đã vào hẳn phòng.

## Thiết kế đợt quái

Mỗi đợt phải có một ý đồ đọc được: ghi vào `intent`, và đặt vị trí, thứ tự theo ý đồ đó.
Không để random toàn bộ. Có thể ghép từ các mẫu sau:

| Mẫu | Cách đặt | Dùng khi |
| --- | --- | --- |
| Phục kích | 3 con quanh Foxy (neo `PLAYER`, bán kính khoảng 5 m, tam giác), trễ nhau 0,35 s | Đợt mở màn, dạy người chơi rằng quái trồi từ đất |
| Gọng kìm | Một nhóm phía bắc Foxy, 0,7 s sau một nhóm phía nam (hoặc tây/đông) | Ép người chơi phải chọn hướng |
| Hàng pháo | Quái bắn xa (Barrel) neo `ISLAND_CENTER`, xếp một hàng dọc mép xa, trễ 0,3 s mỗi con, kèm 1 quái cận chiến neo `PLAYER` | Buộc người chơi phải di chuyển |
| Chặn đường | Elite neo `ISLAND_CENTER`, đặt giữa Foxy và mục tiêu (lối ra, bến), xuất hiện cuối | Đợt giữa và cuối, nhấn mạnh mục tiêu |
| Trùm | Rung lâu (`lead_in_seconds` 1,5 s trở lên), 1–2 elite ở tâm, sau 2 s hộ vệ vây quanh Foxy | Đợt cuối |

Quy tắc:
- Số quái và số elite theo tài liệu bố cục của biome. Nếu tài liệu không ghi thì hỏi game
  designer.
- Nhịp tăng dần: đợt đầu không có elite, elite xuất hiện từ đợt giữa trở đi, đợt cuối mạnh
  nhất.
- Độ lệch neo theo Foxy nên lớn hơn hoặc bằng `minimum_player_distance` + 1 m. Điểm rơi ra
  ngoài đảo hoặc bị chiếm sẽ tự kéo về phía tâm, nên không cần tính chính xác mép đảo.
- Quái bắn xa đặt xa Foxy, quái cận chiến đặt gần Foxy.

## Kiểm tra

```
godot --headless --path . --script .claude/skills/raid-room/scripts/check_raid.gd -- res://…/room_XX.tscn
```

Script kiểm cấu hình. Sau đó nó cho Foxy xuất hiện ở từng cửa như khi vào phòng thật, để
chắc rằng không stage nào tự bắt đầu. Rồi nó chơi từng stage, kiểm khóa cửa, cổng, dọn
stage, mở lại và rương, và in vị trí từng con quái so với Foxy và tâm đảo. Trả mã thoát 1
nếu có lỗi.

## Phục kích không khóa cửa

Một `RaidStage` với `locks_room = false`, không cần `RaidLockdown`, là một ổ phục kích: bước vào
vùng thì quái trồi lên theo đợt, nhưng cửa vẫn mở và không có rương thưởng riêng. Coral Valley
dùng cho `room_21` (ốc dưới cát). Đã dọn thì không phục kích lại
trong lượt chơi.

`RaidLockdown.is_cleared()` cho biết mọi stage của phòng đã dọn chưa (bệ thử thách của `room_16`
dùng để biết khi nào trồi lên).

Hệ Raid cũ theo thủy triều (`RaidEncounter`, `RaidEnemySpawner`) đã được gỡ khi `room_07` trở
thành Trại Cuối Bờ. Đợt quái theo triều giờ dùng `TideWaveDirector` ([flat_tide.md](../world/flat_tide.md#đợt-quái-theo-kịch-bản)).
