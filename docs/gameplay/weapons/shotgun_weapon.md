# Hellfire Blunderbuss

Tên hiển thị là **Hellfire Blunderbuss** (VI: **Súng Hỏa Ngục**), trước đây là Shotgun / Súng hoa cải. Chỉ
đổi chữ hiển thị: `weapon_id = &"shotgun"`, `item_id` (`blueprint_shotgun`, `shotgun_shell`), tên file và
class (`shotgun_*`) giữ nguyên để save cũ vẫn đọc được. Đạn hiển thị là **Hellfire Shell** (VI: Đạn Hỏa Ngục).

Vũ khí tầm xa thứ năm: súng hoa cải hải tặc hai nòng kim loại đen nhám với ổ quay
đồng cổ. Mỗi phát tiêu hao 1 **Hellfire Shell** trong túi đồ (giống cách cung tiêu
hao Wooden Arrow) và bắn ra một chùm đạn hình nón. Súng nạp tối đa 4 viên; bắn hết
phải chờ nạp lại. Skill **Broadside Blast** bắn một phát nổ nón cực mạnh, đẩy lùi kẻ
địch và giật Foxy lùi lại.

## Chỉ số gốc

Các số dưới đây chưa tính Forge hoặc Charm. Tất cả nằm trong
[`weapon_shotgun.tres`](../../../data/weapon/weapon_shotgun.tres) và chỉnh được
trong Inspector.

| Chỉ số | Giá trị |
| --- | --- |
| Category / delivery | RANGED / PROJECTILE (skill: AREA) |
| Damage | 0,85 HP mỗi viên × `pellet_count = 7`; chí mạng 8%, x1,5 |
| Tốc đánh | x0,9; windup / active / recovery 0,1 / 0,04 / 0,42 giây |
| Tầm | 6,5 đơn vị; hỗ trợ ngắm trong nón 60° phía trước |
| Ammo | 1 `shotgun_shell` mỗi phát, 0 SP |
| Băng đạn | `magazine_capacity = 4`, `reload_seconds = 1,8`; chia tốc đánh gốc x0,9 thành 2 giây cho 4 viên |
| Nạp khi rảnh | `idle_reload_seconds = 2,5`: băng còn thiếu tự nạp đầy sau 2,5 giây không bắn |
| CP | 2,5 mỗi viên trúng (tối đa 17,5 mỗi phát) |
| Stagger | 14 × 0,35 mỗi viên |

Inventory và Tortuga hiển thị Damage là tổng 7 viên (5,95) và Attack Speed là nhịp
bền vững đã tính cả thời gian nạp (khoảng 1 phát/giây).

## Đòn thường: chùm đạn

[`shotgun_blast.gd`](../../../gameplay/weapons/attack%20scenes/shotgun_blast.gd) /
`.tscn` kế thừa `WeaponAttack`, bật `persist_after_release` để đạn đã bắn bay hết
dù controller đã sang recovery.

- Các viên trải đều trong `spread_degrees = 32°` quanh hướng ngắm, lệch ngẫu nhiên
  một phần làn (`lane_jitter`), tốc độ 24 u/s ± 12%, dừng ở 82–100% tầm.
- Mỗi viên ray-sweep từng physics tick qua `WORLD | ENEMY_HURTBOX` và dừng ở mục tiêu
  hoặc tường đầu tiên; thêm một ray sát đất bắt `DestructibleProp` / `CrabEgg` thấp.
- Mỗi viên là một hit riêng: kẻ địch đứng càng gần nòng càng ăn nhiều viên. Sát thương
  mỗi viên giữ 100% trong 30% tầm đầu, rồi giảm tuyến tính còn 40% ở cuối tầm
  (`full_damage_fraction`, `far_damage_multiplier`). Mỗi viên đẩy lùi
  `pellet_knockback = 0,35` × hệ số Forge.
- Một `HitBox` không shape được re-arm cho từng viên để giữ đúng luồng
  `damage_prepared` / `damage_applied` (chí mạng, Charm, CP).
- Mỗi viên là một quả đạn tròn nóng chảy viền mực (`ball_size = 0,82`) kéo đuôi lửa từ
  `assets/vfx/fire_trails/Fire_Trail.tscn` (`trail_width_scale`, `trail_time_scale`). Cứ 2
  viên có 1 viên kéo đuôi (`trail_every_nth_ball`). Viên hết tầm nổ lụp bụp (`burnout_scale`).
- Giật lùi nhẹ mỗi phát: Foxy bị đẩy lùi 5 u/s trong 0,12 giây (khoảng 0,4 đơn vị).
- Feedback: lửa nòng, vụ nổ cartoon, tia lửa, khói, vỏ đạn văng ra và nảy trên sàn, flash
  nhẹ; mỗi mục tiêu chỉ có một cụm nổ, một lần kick sprite, hitstop cục bộ và âm trúng
  mỗi phát.

## Băng đạn và nạp đạn

[`WeaponMagazine`](../../../gameplay/weapons/weapon_magazine.gd) giữ luật nạp, được
`WeaponController.magazine` sở hữu. Số viên đã nạp và timer nạp nằm trên
`WeaponInstance` (`loaded_rounds`, `reload_remaining`).

- Item vẫn là nguồn dữ liệu chính: mỗi phát trừ 1 Hellfire Shell khỏi Inventory như mọi
  ammo khác. Băng đạn chỉ quyết định *khi nào* được bắn. Số viên sẵn sàng =
  `min(viên đã nạp, số Shell còn trong túi)`.
- Bắn viên cuối → tự nạp ngay (chạy song song recovery). Trong lúc nạp, đòn thường bị
  từ chối; skill vẫn dùng được; dash vẫn được và không hủy nạp.
- Băng trống và túi còn Shell → nạp. Hết Shell → không nạp; nhặt/mua Shell là bắn được
  ngay số viên vừa có (tối đa 4).
- Đổi sang vũ khí khác hủy lần nạp dở, giữ số viên đã nạp.
- Thời gian nạp tỉ lệ với số viên thực sự nạp thêm (tính cả số Shell còn trong túi).
  Hellfire Blunderbuss chưa Forge (tốc đánh gốc x0,9): 1 viên mất 0,5 s; 2 viên 1 s;
  3 viên 1,5 s; 4 viên 2 s. Forge tốc đánh tiếp tục chia thời gian này cho hệ số Forge.
- Giữ chuột trái tiếp tục bắn liên tục; khi băng trống, Player chờ nạp xong rồi bắn tiếp.

| API (`controller.magazine`) | Ý nghĩa |
| --- | --- |
| `rounds_changed(weapon)` | Số viên thay đổi: bắn, nạp xong |
| `reload_started(weapon, duration_seconds)` / `reload_finished(weapon)` | Bắt đầu / xong nạp |
| `get_capacity`, `get_loaded_rounds`, `is_reloading`, `get_reload_progress` | Đọc trạng thái |
| `request_reload(weapon)` | Nạp khi băng chưa đầy và còn Shell |

Vũ khí khác có thể dùng cơ chế này chỉ bằng cách đặt `magazine_capacity > 0` và
`ammo_cost > 0` trong `AttackData` (nhóm **Magazine**).

## HUD băng đạn

[`magazine_display.gd`](../../../gameplay/player/hud/magazine_display.gd), node
`PlayerHUD/ChaosControl/MagazineDisplay`, chỉ hiện khi vũ khí đang cầm có băng đạn.

- 4 ô đạn bo góc bên trái khung Chaos. Viên còn trong băng có màu; viên đã bắn là cùng
  hình đó tô xám. Hình đạn luôn giữ đúng tỉ lệ, không bị kéo giãn theo ô. HUD không hiện
  số Shell dự trữ.
- Bắn: vỏ đạn bật ra khỏi ô, xoay và mờ dần.
- Nạp: thanh thuốc súng màu cam chạy, chữ **RELOADING**, từng viên rơi vào ô xám kèm tiếng
  lắp đạn; xong nạp có tiếng kéo bơm và viền ô chớp vàng. Một vòng nạp nhỏ hiện trên đầu
  Foxy để người chơi không phải nhìn xuống HUD.
- Hết Shell: cả 4 viên xám, viền ô nhấp nháy đỏ, chữ **NO SHELLS**.
- Bấm bắn khi đang nạp/hết đạn: hàng đạn rung ngang và có tiếng cò rỗng (giới hạn 0,35 giây).

Layout, kích thước ô, hình đạn, font size, bán kính vòng và âm thanh nằm trong export của
script.

## Skill: Broadside Blast

[`shotgun_broadside.gd`](../../../gameplay/weapons/attack%20scenes/shotgun_broadside.gd) /
`.tscn`. Cần đầy CP như mọi secondary, **không tốn Shell**.

| Thông số | Giá trị |
| --- | --- |
| Damage | 12 HP mỗi mục tiêu ở gần, giảm còn 60% (7,2 HP) ở cuối tầm; popup nhấn mạnh |
| Vùng | Nón 70°, tầm 5,5 (+0,45 cho bán kính hurtbox); tường chặn |
| Stagger / knockback | Stagger × 4; knockback 3,4 × Forge, luôn đẩy ra xa Foxy |
| Giật lùi | Rất mạnh: Foxy bị đẩy lùi 22 u/s trong 0,34 giây (khoảng 5 đơn vị); tường chặn, mép vực thì không |
| Windup / active / recovery / cooldown | 0,4 / 0,05 / 0,4 / 0,8 giây |

- Windup: màn hình tối dần quanh viền, 3 đuôi lửa xoáy ốc hút vào nòng, quả đạn nén ở
  nòng phình to, vòng sáng co về chân Foxy, tàn lửa bốc lên, hình nón cảnh báo trên mặt
  đất, tiếng ngòi nổ rít và rung màn hình tăng dần.
- Nổ: nova ở nòng, sóng lửa quét theo nón trên mặt đất, nứt đất và vết cháy, 5 cột lửa
  cartoon lan dần ra xa, 3 quả đạn đại bác và 7 quả đạn nhỏ kéo đuôi lửa, chữ
  **KA-BOOM!**, flash, 1 sóng khúc xạ, 3 nhịp rung và tiếng nổ dội.
- Chiến đấu: slow motion + zoom nhẹ (preset `broadside` của `CombatMomentController`),
  hitstop 0,13 giây khi trúng, kẻ địch trúng đạn bốc cháy khi bị hất lùi
  (`burn_seconds`), Foxy trượt lùi tung bụi cát.
- Mỗi kẻ địch chỉ trúng một lần; kiểm tra tầm nhìn bằng `HarpoonThrust.solid_hit`. Đạn và
  vụ nổ cuối tầm chỉ là hình ảnh.

## Ngân sách hiệu ứng

Để chạy được trên máy yếu: đuôi lửa chỉ giữ lớp thân và viền (bỏ distortion và khói của
asset), đòn thường chỉ một nửa số đạn có đuôi, mọi quad dùng chung một mesh, đòn thường không tạo đèn động hay sóng
khúc xạ, đạn nhỏ kết thúc bằng một đám nổ duy nhất. Khi cần giảm thêm: hạ
`visual_pellet_count`, `charge_trail_count`, `burnout_scale` hoặc tăng
`trail_every_nth_ball`.

## Hình ảnh, âm thanh

| File | Nội dung |
| --- | --- |
| `assets/sprites/items/equipment/Shotgun.png` | Icon vũ khí |
| `assets/sprites/items/shotgun_shells.png`, `shotgun_shell.png` | Icon item và hình đạn gốc |
| `assets/ui/player_hud/shotgun/shell_loaded.png`, `shell_spent.png` | Bản cắt gọn 102×128 của `shotgun_shell.png`: có màu và tô xám (HUD, vỏ văng). Đổi hình gốc thì tạo lại 2 file này |
| `assets/sprites/items/blueprints/shotgun_blueprint.png` | Blueprint |
| `assets/ui/player_hud/weapon_skills/Broadside_Blast.png` | Icon skill |
| `gameplay/player/weapon_spine_animator.gd` | Foxy giữ nguyên rig Spine, cầm ảnh shotgun mới: ngắm, bắn, giật, hạ súng; xem [animation Spine](spine_weapon_animation.md) |
| `gameplay/weapons/shotgun_fx.gd`, `.gdshader` | VFX procedural dùng chung (vụ nổ cartoon, đạn tròn, lửa, khói, sóng nón, nứt đất, vỏ đạn) |
| `gameplay/weapons/shotgun_pellet_visual.gd` | Quả đạn tròn + đuôi lửa |
| `gameplay/weapons/shotgun_screen_dim.gd`, `.gdshader` | Làm tối viền màn hình khi tụ lực |
| `assets/audio/combat/shotgun_*.wav` | Âm bắn, skill, ngòi nổ, lắp đạn, kéo bơm, cò rỗng (mono 32 kHz, nhập QOA). Tạo lại bằng `python tools/audio/make_shotgun_sounds.py` |

Sprite Foxy được ghép từ sheet harpoon (tư thế cầm ngang hông bằng hai tay): cây lao
được thay bằng khẩu súng theo cùng đường cầm, tay Foxy được giữ đè lên báng. PlayerVisual
chọn sheet theo `weapon_id == &"shotgun"` với prefix `attack_bow`.

## Kinh tế và mở khóa

- Item `data/items/consumables/shotgun_shell.tres`, stack 99. Silas luôn bán bó
  gói mặc định 4 Shell giá 16 Gold, không mua lại. Mua theo số viên: 1/4/5/10/20 viên
  lần lượt giá 4/16/16/32/64 Gold (giá gốc trước ưu đãi lều Silas).
- Blueprint `data/items/blueprints/shotgun_blueprint.tres` là phần thưởng của Misty Swamp
  (`misty_swamp/map/room_08`); nhặt bản vẽ mở công thức Hellfire Blunderbuss tại Master Tortuga. Rương
  phòng ẩn `room_12` của Coral Valley nay trả bản vẽ Thunderpike.
- Tortuga: 300 Gold + 4 Gunpowder Bag + 2 Cannonball. Forge material: Gunpowder Bag hoặc
  Hard Stone.
- Foxy trong `foxy.tscn` sở hữu sẵn Hellfire Blunderbuss (giống các vũ khí khác hiện đang mở để
  playtest) và có 24 Shell khởi đầu.

## Chơi thử

Chạy `world/biomes/coral_valley/map/room_01.tscn`, mở túi đồ → Weapons → Equip Hellfire Blunderbuss. Chuột trái bắn,
giữ để bắn liên tục; chuột phải khi đầy CP để dùng Broadside Blast.
