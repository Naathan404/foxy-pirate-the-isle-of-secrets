# Hệ thống Sương mù, Vũng lầy & Thực vật Đầm lầy (Fog, Mud & Swamp Flora)

Tài liệu mô tả kiến trúc, đặc điểm hiển thị, business logic và **hướng dẫn setup trực tiếp trong Godot Editor** cho 2 loại sương mù (`world/gimmick/fog/`), vũng lầy chặn Dash (`world/gimmick/mud/`) cùng hệ thực vật 3 loại kích hoạt trực tiếp khi đánh (`world/gimmick/swamp_flora/`), dùng cho biome như *Misty Swamp* trong [Thiết kế màn chơi](level_design.md).

## Tổng quan 2 loại sương mù

| Thuộc tính | Loại 1 — `AmbientFogCloud` | Loại 2 — `DenseFogZone` |
| --- | --- | --- |
| Scene / Script | [ambient_fog_cloud.tscn](../../world/gimmick/fog/ambient_fog_cloud.tscn) · [ambient_fog_cloud.gd](../../world/gimmick/fog/ambient_fog_cloud.gd) | [dense_fog_zone.tscn](../../world/gimmick/fog/dense_fog_zone.tscn) · [dense_fog_zone.gd](../../world/gimmick/fog/dense_fog_zone.gd) |
| Phạm vi áp dụng | Kết hợp **màng sương gây mù toàn màn hình** (`ScreenFogVeil`, `CanvasLayer layer = -1`) và **mây bay tầng cao** (`hover_height_meters = 10.5 m`, cao hơn hẳn Foxy & `OakTree`) | Vùng cố định trong thế giới 3D (`Node3D`, đặt trực tiếp trên map) |
| Độ che khuất | Ở ngoài vùng sương giữ lớp phủ mờ **rất nhẹ** (`outside_screen_veil_scale = 0.22`); khi bước vào `DenseFogZone`, lớp sương **kéo êm từ rìa màn hình** (`blind_creep_in_speed = 0.45`, ~`2.22 s`) với **vùng nhìn mờ rất nhỏ quanh Player** (`screen_center_window_radius = 0.11`, `screen_center_clarity = 0.22`) — **vẫn giữ một lớp sương mỏng trên người chứ không cắt rỗng**, và tăng dần ra ngoài theo dải mây tự nhiên. Khi bước ra hoặc kích hoạt hoa soi, độ mù **tan từ từ đồng bộ gần với tốc độ mù** (`blind_clear_out_speed = 0.56`, `mist_vision_transition_speed = 0.62`, ~`1.6–1.8 s`) | Vùng sương 3D mềm; khi chưa dùng hoa soi **làm mỏng một khoảng nhỏ quanh Foxy để luôn thấy nhân vật** (`passive_reveal_radius_meters = 1.1 m`, `passive_core_min_density = 0.26`) và **tăng độ dày dần đều** ra xung quanh theo dải mây (không cắt viền sắc) |
| Biến động & tan | Mây tầng cao bay chậm & cuộn nhẹ; khi có **Mist-Sight** giảm cả màng phủ (`mist_vision_veil_scale = 0.18`) lẫn mây tầng cao (`mist_vision_cloud_scale = 0.22`) | Biến động nhẹ tại chỗ; chuyển giữa trạng thái thường (sương mỏng quanh người `1.1 m`) và **Mist-Sight** (tan rộng vừa phải `1.5 m`) mượt mà |
| Cơ chế tương tác | Giới hạn tầm nhìn ngoại vi tự nhiên theo làn mây, không cắt hình tròn cứng; kích hoạt **LuminousBloom** làm dịu cả mây tầng cao lẫn màn sương | **Không cắt lỗ rỗng hoàn toàn** (`passive_core_min_density = 0.26`); khi có **Mist-Sight** từ **LuminousBloom**, khoảng mở rộng vừa phải (`reveal_radius_meters = 1.5 m`, `reveal_softness_meters = 2.3 m`, `cleared_residual_opacity = 0.20`) |
| Thay đổi kích thước | Chỉnh `cloud_count`, `cloud_size`, `cloud_scale`, `roam_area_size`, `hover_height_meters` trong Inspector | Chỉnh trực tiếp `size` (`Vector2`) và `fog_height` trong Inspector |

---

## Đèn Soi Sương

Đòn của Foxy thắp đèn; đánh trúng đèn đang sáng thì đèn vẫn sáng, để cú chém quái không làm tắt đèn của chính mình. Đòn quái dập đèn đang sáng. Khi đèn tắt, chỉ còn đốm cam đỏ và sương bắt đầu phủ lại vùng quanh đèn.

## Gợn nước trong sương

`ShallowWaterRegion` tạo gợn xanh cho Foxy và gợn đỏ cho quái di chuyển trên mặt nước. Quái thường tạo một vòng, quái trong nhóm `elite_enemy` tạo hai vòng đồng tâm với bán kính vòng ngoài lớn hơn 25%. Đom đóm và Venom Vine đang chui đất không để lại gợn. Gợn đỏ có viền tương phản và được vẽ trên các lớp sương 3D, nên người chơi có thể lần theo dấu nước trong khi sương vẫn che thân quái. Chỉnh khoảng cách giữa các gợn qua `step_stride_meters` trên vùng nước.

## Hệ thống Thực vật Đầm lầy (`SwampFloraPlant` — 3 loại)

Kế thừa [destructible_prop.gd](../../world/objects/destructible_prop.gd), mỗi cây có **collider vật lý chặn di chuyển (`MovementBody` lớp `256`)** cho tới khi bị đánh vỡ sau **3 lần đánh** (`hits_required = 3`, lắc qua lại ngang theo gió, vỡ vụn thành mảnh lá + chớp tắt sụp xuống khi bị tiêu diệt rồi mọc lại sau `respawn_seconds`), **không làm nhân vật bị đánh văng ra** và **tác động trực tiếp lên `Player`**. Toàn bộ phản hồi được thể hiện **thuần túy bằng hiệu ứng gắn trực tiếp trên `Foxy`** ([swamp_flora_feedback.gd](../../gameplay/player/effects/swamp_flora_feedback.gd)) — không hiện chữ hay badge mô tả trạng thái lên màn hình. Dưới gốc mỗi cây có vòng `GimmickCue` ([gimmick_cues.md](gimmick_cues.md)): vàng là đánh được, đầy dần theo số nhát, xám là đang mọc lại:

| Scene / Script | Vai trò | Hiệu ứng thuần túy trực tiếp trên Foxy | Mặc định |
| --- | --- | --- | --- |
| **1. `LuminousBloom`** *(Hạt Soi Sáng)*<br>[luminous_bloom.tscn](../../world/gimmick/swamp_flora/luminous_bloom.tscn) · [luminous_bloom.gd](../../world/gimmick/swamp_flora/luminous_bloom.gd) | **Có lợi (Tầm nhìn)** | Gọi `player.apply_mist_vision()` để giảm sâu sương ngoại vi + mây tầng cao Loại 1 và mở khoảng tan của `DenseFogZone` (`1.5 m` + `reveal_burst_at_world_point`). Trên `Foxy` hiện cụm **5 đom đóm tròn** bay quanh (`MistFirefly0..4`), hạt sáng (`MistSightMotes`) và đèn soi `MistSightLight` (không có vòng mặt đất, không chữ HUD) | `14.0 s`, bán kính nổ sương `3.4 m`, hồi `18.0 s` |
| **2. `GaleBulb`** *(Bông Bật Gió / Lội Bùn)*<br>[gale_bulb.tscn](../../world/gimmick/swamp_flora/gale_bulb.tscn) · [gale_bulb.gd](../../world/gimmick/swamp_flora/gale_bulb.gd) | **Có lợi (Di chuyển & Bỏ qua bùn)** | Gọi `player.apply_speed_boost()` — vừa tăng tốc chạy vừa **bỏ qua làm chậm 30% của bùn lầy và mở khóa `Shift` Dash bình thường trên bùn**, không đánh văng người chơi; trên `Foxy` hiện cú bật nhảy nhẹ tại chỗ (`WindHop`), **4 đốm gió tròn xanh ngọc** (`WindWisp0..3`) + vệt gió `WindSurgeTrail` và thoát dáng lún bùn (không vòng mặt đất, không chữ HUD) | Tốc độ chạy `1.30×`, lội & Dash bùn bình thường, không bị quái làm chậm (độc, choáng, trói; sát thương độc vẫn tính) (`5.0 s`), không đẩy văng (`0.0 m/s`), hồi `15.0 s` |
| **3. `BlastGourd`** *(Bầu Nổ)*<br>[blast_gourd.tscn](../../world/gimmick/swamp_flora/blast_gourd.tscn) · [blast_gourd.gd](../../world/gimmick/swamp_flora/blast_gourd.gd) | **Có lợi (Tấn công)** | Đánh **1 lần** là quả bay theo hướng đòn đánh, nổ khi trúng quái, chạm tường hoặc vật cản, hoặc hết tầm. Vụ nổ chỉ gây sát thương cho quái và Boss; không làm đau Foxy, không phá đồ, không kích trụ hay cây khác. Bay qua được mặt nước | Bay `14 m/s`, tầm `10 m`, bán kính nổ `3 m`, `6 HP`, hồi `12.0 s` |

---

## Bẫy địa hình — Vùng bùn lầy (`MudZone`)

`MudZone` là **một vùng địa hình thực thụ** (không còn là vũng nhỏ cục bộ với bọt tĩnh) theo thiết kế biome *Misty Swamp* ([mud_zone.tscn](../../world/gimmick/mud/mud_zone.tscn) · [mud_zone.gd](../../world/gimmick/mud/mud_zone.gd) · [mud_anim_pool.gd](../../world/gimmick/mud/mud_anim_pool.gd) · [mud_surface.gdshader](../../world/gimmick/mud/mud_surface.gdshader)):

- **Di chuyển nặng chỉ còn 30% tốc độ thường (`0.30×`), Khóa Dash (`Shift`), Ngắt bụi đất khô & Tư thế lội bùn trên `Foxy`:** Khi `Foxy` bước vào vùng bùn, hệ thống áp dụng `set_in_mud_by(..., true)`, `set_surface_move_modifier(..., 0.30)` và `set_dash_blocked_by(..., true)` (không hiện chữ thông báo, không badge HUD và không sinh hạt bùn quanh người chơi). Trạng thái lội lầy thể hiện qua dáng chân lún sâu (`-0.13 m`), nghiêng người nặng nhọc khi lội hoặc giật nhẹ khi bấm `Shift` bị khóa, kết hợp dấu chân tròn + nổ nước & loang bùn ngay trên mặt bùn. [run_dust_effect.gd](../../gameplay/player/effects/run_dust_effect.gd) kiểm tra `player.is_in_mud()` để **ngừng hoàn toàn khói bụi đất khô**.
- **Hình khối hữu cơ từ nhiều bãi tròn ghép mượt (không viền, không hình vuông):** Mọi `MudZone` (`ORGANIC_BOG`, `CHANNEL_BELT`, `BROAD_MARSH`) đều được ghép từ nhiều bãi tròn chồng lấn (`_local_circles` + tùy chọn `extra_circles`) qua hàm smooth-min (`metaball_smoothness_meters = 1.05 m`) trong [mud_surface.gdshader](../../world/gimmick/mud/mud_surface.gdshader) thay cho mọi khối vuông. Khi nhiều `MudZone` đặt sát hoặc chồng lên nhau (`auto_merge_nearby = true`, `merge_bridge_meters = 1.25 m`), các vùng tự hợp nhất thành **một mặt bùn chung liền mạch**, xóa sạch viền ranh giới giữa từng vùng.
- **Vết lún dấu chân dạng bước chân bùn tan nhanh (`trail_map`):** Mỗi bước đi của `Foxy` khắc vết bùn tròn xen kẽ trái/phải vào texture động `128×128` (`trail_map`) tạo **dấu chân lún đọng nước + gờ bùn nhẹ** trải đều trên cả cụm bùn hợp nhất, rồi tự tan nhanh sau `trail_lifetime_seconds` (`1.8 s`).
- **Animation bề mặt riêng biệt (không dùng hình bọt tĩnh):** Sử dụng nền bùn liền mạch không bọt (`Mud_Terrain_Bog.png` / `Mud_Terrain_Silt.png`) kết hợp 3 sprite-sheet frame animation (`MudAnimPool`): **bong bóng bùn sủi & vỡ (`Mud_Bubble_Sheet.png`)**, **hoạt ảnh nổ nước bùn bắn tung quanh bước chân (`Mud_Splash_Sheet.png`)**, và **vết loang bùn lan rộng (`Mud_Spread_Sheet.png`)**.
- **Chồng lấp an toàn & bỏ qua bùn bằng `GaleBulb`:** Tất cả modifier và trạng thái `is_in_mud()` theo dõi theo `get_instance_id()` từng vùng; khi có hiệu lực của `GaleBulb` (`has_speed_boost()`), `Foxy` tự động bỏ qua hệ số làm chậm `0.30`, mọi hiệu ứng làm chậm từ quái và mở khóa lại `Shift` Dash để di chuyển & lướt bình thường trên bùn.

---

## Hướng dẫn Setup trong Godot Editor (Node nào & Chỉnh ở đâu)

### Bước 1 — Gắn Sương và Thực vật vào scene màn chơi
Mở scene phòng chơi (tham khảo mẫu tại [fog_test.tscn](../../world/tests/fog_test.tscn)):

1. **Sương Loại 1 (`AmbientFogCloud`):**
   - Instance `res://world/gimmick/fog/ambient_fog_cloud.tscn`.
   - Với camera nghiêng `-45°`, đặt vị trí dịch về `+Z` (ví dụ `Vector3(0, 0, 10)`) để mây ở độ cao `10.5 m` trôi ngang khu vực trung tâm sân chơi. Gán `player` tới `Foxy` *(tự động tìm `GameManager.player` hoặc group `"player"` nếu để trống)*.
2. **Sương Loại 2 (`DenseFogZone`):**
   - Instance `res://world/gimmick/fog/dense_fog_zone.tscn`, chỉnh `size` (`Vector2`) và xoay tự do theo trục Y; gán `player` tới `Foxy`.
3. **Thực vật Đầm lầy (đặt trực tiếp trên mặt đất):**
   - Instance `luminous_bloom.tscn`, `gale_bulb.tscn`, `blast_gourd.tscn` dọc lối đi trước và bên trong vùng sương.
4. **Vũng lầy (`MudZone`, đặt sát mặt đất `Y = 0`):**
   - Instance `res://world/gimmick/mud/mud_zone.tscn`, chỉnh `size` (`Vector2`), xoay Y hoặc bật `flip_h`/`flip_v`, chọn `variant` (`RANDOM` hoặc `0..3`) để tạo các vũng đa dạng dọc đường đi hay dưới màn sương.

### Bước 2 — Bảng điều chỉnh nhanh trong Inspector

#### Trên node `AmbientFogCloud` (Loại 1 — Màng gây mù + Mây tầng cao)
| Nhóm Inspector | Thuộc tính | Mặc định | Cách chỉnh |
| --- | --- | --- | --- |
| **Thickness & Density** | `fog_density` / `base_cloud_opacity` | `1.0` / `0.68` | Độ dày chung cho cả mây tầng cao, màng phủ và bụi hạt |
| **Screen Haze Layer** | `enable_screen_veil` / `screen_veil_layer` | `true` / `-1` | Bật/tắt lớp phủ toàn màn hình; `-1` nằm trên thế giới 3D nhưng dưới vignette (`0`) & HUD (`1`) |
| **Screen Haze Layer** | `screen_base_opacity` / `screen_edge_opacity` / `screen_cloud_opacity` | `0.46` / `0.88` / `0.48` | Cường độ sương ngoại vi nền, viền mờ rìa màn hình và độ nổi của cuộn mây trên màn hình |
| **Screen Haze Layer** | `screen_center_window_radius` / `screen_center_clarity` | `0.11` / `0.22` | Khoảng nhìn mỏng nhỏ giữ lại ngay quanh Player (chừa một lớp sương mỏng thay vì cắt rỗng) |
| **Screen Haze Layer** | `blind_only_inside_fog_zone` / `outside_screen_veil_scale` | `true` / `0.22` | Chỉ bật sương ngoại vi mạnh khi Player đi vào `DenseFogZone`; ở ngoài giữ lớp mờ rất nhẹ (`0.22`) |
| **Screen Haze Layer** | `mist_vision_veil_scale` / `mist_vision_cloud_scale` | `0.18` / `0.22` | Hệ số giảm cả màng phủ màn hình lẫn mây tầng cao khi đang có hiệu lực `LuminousBloom` (`1.0` để không giảm) |
| **Screen Haze Layer** | `blind_creep_in_speed` / `blind_clear_out_speed` / `mist_vision_transition_speed` | `0.45` / `0.56` / `0.62` | Tốc độ sương bò vào (`~2.2 s`) và tốc độ tan sương khi thoát/dùng hoa soi (`~1.6–1.8 s`, ngắn hơn chút so với lúc mù) |
| **Cloud Layout & Flight** | `cloud_size` / `cloud_scale` | `Vector2(10.5, 7.2)` / `1.0` | Kích thước gốc (mét) và hệ số phóng to/thu nhỏ nhanh (`0.25..4.0`) |
| **Cloud Layout & Flight** | `cloud_count` / `roam_area_size` / `hover_height_meters` | `4` / `Vector2(18, 10)` / `10.5 m` | Số đám mây, phạm vi bay và độ cao an toàn phía trên Foxy & cây `OakTree` |
| **Appearance & Particles** | `morph_speed` / `particles_per_cloud` | `0.08` / `20` | Tốc độ biến hình nhẹ của shader mây và số hạt bụi theo từng đám mây |

#### Trên node `DenseFogZone` (Loại 2 — Vùng sương dày)
| Nhóm Inspector | Thuộc tính | Mặc định | Cách chỉnh |
| --- | --- | --- | --- |
| **Zone Area** | `size` / `fog_height` / `edge_softness` | `Vector2(14, 12)` / `3.2 m` / `2.6 m` | Kích thước vùng che phủ theo X/Z, chiều cao và độ loang mềm viền ngoài |
| **Close-Range Reveal** | `require_mist_vision` | `true` | Chế độ `Mist-Sight` mở vùng nhìn rộng hơn khi chém `LuminousBloom`; khi chưa có chỉ mỏng nhẹ một khoảng nhỏ ngay trên người |
| **Close-Range Reveal** | `passive_reveal_radius_meters` / `passive_reveal_softness_meters` / `passive_core_min_density` | `1.1 m` / `1.9 m` / `0.26` | Vùng sương mỏng quanh Player khi chưa có `LuminousBloom`: đủ để thấy Foxy, chưa đủ để thấy đường |
| **Màu theo khu** | `fog_color` / `fog_shadow_color` / `density` / `edge_softness` | Theo khu; `density` 0.65–0.75, viền 3.4–4 m | Sương dày cùng tông với khu (đỏ ở Hồ Máu, tím ở Rừng Nấm…), không để trắng đặc |
| **Close-Range Reveal** | `reveal_radius_meters` / `reveal_softness_meters` | `1.5 m` / `2.3 m` | Bán kính mở rộng vừa phải khi có `Mist-Sight` và độ chuyển tiếp mềm ra sương đặc |
| **Close-Range Reveal** | `fog_clear_speed` / `fog_regrow_speed` / `cleared_residual_opacity` | `0.85` / `0.85 m/s` / `0.20` | Tốc độ tan êm (`~1.6–1.8 s`), tốc độ sương bò dày lại từ sương lân cận và lớp sương nhẹ giữ ở tâm |

#### Trên node `MudZone` (Vùng địa hình bùn cản bước & cấm Dash)
| Nhóm Inspector | Thuộc tính | Mặc định | Cách chỉnh |
| --- | --- | --- | --- |
| **Hazard & Terrain Shape** | `size` / `terrain_shape` | `Vector2(10.5, 6.4)` / `ORGANIC_BOG` | Khoảng phủ X/Z và kiểu cụm nhiều bãi tròn (`ORGANIC_BOG`, `CHANNEL_BELT`, `BROAD_MARSH`) — không còn hình vuông |
| **Hazard & Terrain Shape** | `auto_merge_nearby` / `merge_bridge_meters` / `metaball_smoothness_meters` | `true` / `1.25 m` / `1.05 m` | Tự động nối các `MudZone` gần nhau thành một vùng bùn liền mạch không viền và chỉnh độ bo mềm eo nối giữa các bãi tròn |
| **Hazard & Terrain Shape** | `move_speed_multiplier` / `block_dash` | `0.30` / `true` | Hệ số tốc độ chạy trong bùn (`0.30` = còn 30% tốc độ thường) và bật/tắt khóa `Shift` Dash |
| **Visual & Trail Simulation** | `terrain_style` / `swirl_speed` / `sheen_strength` | `RANDOM (-1)` / `0.16` / `0.28` | Chọn nền bùn không bọt `BOG_PEAT (0)`, `WET_SILT (1)` hoặc `RANDOM`, tốc độ xô bùn nhẹ và ánh ướt |
| **Visual & Trail Simulation** | `trail_lifetime_seconds` / `animate_surface_events` | `1.8 s` / `true` | Thời gian vết bùn bước chân tan lại vào nền bùn và bật/tắt `MudAnimPool` |

---

## Thử nghiệm và kiểm tra

- Scene mẫu có sẵn 2 loại sương, 4 vũng lầy `MudZone` và đầy đủ 3 loại thực vật đầm lầy: [fog_test.tscn](../../world/tests/fog_test.tscn) (nhấn **F6** trong Godot Editor; thử bước vào vũng bùn nhấn **Shift**, rồi chém **GaleBulb** để bật thoát).
- Bộ test headless:

```powershell
& 'C:\Program Files\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://test/fog_system_test.gd
```
