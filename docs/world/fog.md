# Hệ thống Sương mù, Vũng lầy & Thực vật Đầm lầy (Fog, Mud & Swamp Flora)

Tài liệu mô tả kiến trúc, đặc điểm hiển thị, business logic và **hướng dẫn setup trực tiếp trong Godot Editor** cho 2 loại sương mù (`world/gimmick/fog/`), vũng lầy chặn Dash (`world/gimmick/mud/`) cùng hệ thực vật 3 loại kích hoạt trực tiếp khi đánh (`world/gimmick/swamp_flora/`), dùng cho biome như *Misty Swamp* trong [Thiết kế màn chơi](level_design.md).

## Tổng quan 2 loại sương mù

| Thuộc tính | Loại 1 — `AmbientFogCloud` | Loại 2 — `DenseFogZone` |
| --- | --- | --- |
| Scene / Script | [ambient_fog_cloud.tscn](../../world/gimmick/fog/ambient_fog_cloud.tscn) · [ambient_fog_cloud.gd](../../world/gimmick/fog/ambient_fog_cloud.gd) | [dense_fog_zone.tscn](../../world/gimmick/fog/dense_fog_zone.tscn) · [dense_fog_zone.gd](../../world/gimmick/fog/dense_fog_zone.gd) |
| Phạm vi áp dụng | Kết hợp **màng sương gây mù toàn màn hình** (`ScreenFogVeil`, `CanvasLayer layer = -1`) và **mây bay tầng cao** (`hover_height_meters = 10.5 m`, cao hơn hẳn Foxy & `OakTree`) | Vùng cố định trong thế giới 3D (`Node3D`, đặt trực tiếp trên map) |
| Độ che khuất | Ở ngoài vùng sương giữ lớp phủ mờ **rất nhẹ**; **chỉ khi bước vào vùng `DenseFogZone`** mà chưa có **Mist-Sight** mới kích hoạt **mù mạnh toàn màn hình** (`92%–96%`); chỉnh qua `outside_screen_veil_scale`, `screen_base_opacity`, `screen_edge_opacity` | Lõi che kín **hoàn toàn** bên dưới; lớp viền ngoài mềm mịn |
| Biến động & tan | Mây tầng cao bay chậm & cuộn nhẹ, **không bao giờ tan** | Biến động rất nhẹ nhàng tại chỗ như khối sương nặng |
| Cơ chế tương tác | Ở ngoài vùng sương thì nhìn rõ (`outside_screen_veil_scale = 0.22`); bước vào vùng sương khi chưa chém **LuminousBloom** sẽ bị mù màn hình, kích hoạt **LuminousBloom** hoặc bước ra khỏi vùng sương thì dịu lại ngay | **Không tan** khi bước vào bình thường (`require_mist_vision = true`); **chỉ mở đường nhìn gần** trong khi hiệu lực soi sương của **LuminousBloom** còn tồn tại, rồi kéo dày trở lại ngay khi hết thời gian |
| Thay đổi kích thước | Chỉnh `cloud_count`, `cloud_size`, `cloud_scale`, `roam_area_size`, `hover_height_meters` trong Inspector | Chỉnh trực tiếp `size` (`Vector2`) và `fog_height` trong Inspector |

---

## Hệ thống Thực vật Đầm lầy (`SwampFloraPlant` — 3 loại)

Kế thừa [destructible_prop.gd](../../world/objects/destructible_prop.gd), không nhặt vào túi đồ hay tích trữ mà **tác động trực tiếp lên `Player` ngay khi chém/bắn vỡ** (có thể hồi mọc lại sau `respawn_seconds`, đặt `0` nếu chỉ dùng 1 lần). Toàn bộ phản hồi thị giác được gắn trực tiếp trên **`Foxy`** ([swamp_flora_feedback.gd](../../gameplay/player/effects/swamp_flora_feedback.gd)) và HUD để người chơi cảm nhận tức thì:

| Scene / Script | Vai trò | Hiệu ứng & phản hồi trực tiếp trên Foxy | Mặc định |
| --- | --- | --- | --- |
| **1. `LuminousBloom`** *(Hạt Soi Sáng)*<br>[luminous_bloom.tscn](../../world/gimmick/swamp_flora/luminous_bloom.tscn) · [luminous_bloom.gd](../../world/gimmick/swamp_flora/luminous_bloom.gd) | **Có lợi (Tầm nhìn)** | Gọi `player.apply_mist_vision()` để làm dịu mù Loại 1 và mở đường nhìn gần xuyên `DenseFogZone`, đồng thời đánh bật lỗ sáng tại cả cây lẫn quanh `Foxy` (`reveal_burst_at_world_point`). Trên `Foxy` xuất hiện vòng đèn soi sương `MistSightRing`, đèn `MistSightLight`, đom đóm `MistSightMotes`, flash ánh vàng-lục + chữ nổi `MIST SIGHT! Clears Fog` và huy hiệu `Mist Sight · Clears Fog XXs` | `14.0 s`, bán kính nổ sương `5.5 m`, hồi `18.0 s` |
| **2. `GaleBulb`** *(Bông Bật Gió)*<br>[gale_bulb.tscn](../../world/gimmick/swamp_flora/gale_bulb.tscn) · [gale_bulb.gd](../../world/gimmick/swamp_flora/gale_bulb.gd) | **Có lợi (Di chuyển)** | Bùng luồng gió hất vọt `Foxy` (`apply_environment_push()` — vượt được cả vũng bùn cấm Dash), kèm rung camera nhẹ, cú bật nhún lên (`WindHop`), vòng xoáy `WindSurgeRing` + vệt gió `WindSurgeTrail` chạy theo người trong suốt buff `apply_speed_boost()`, flash viền xanh ngọc + chữ nổi `WIND SURGE! Blast + Speed` và huy hiệu `Wind Surge · +Speed XXs` | Đẩy `15.5 m/s` (`0.44 s`), tăng tốc `1.50×` (`5.0 s`), hồi `15.0 s` |
| **3. `MireSporePod`** *(Túi Bào Tử Độc)*<br>[mire_spore_pod.tscn](../../world/gimmick/swamp_flora/mire_spore_pod.tscn) · [mire_spore_pod.gd](../../world/gimmick/swamp_flora/mire_spore_pod.gd) | **Có hại (Bất lợi)** | Gây choáng xoay màn hình `apply_dizzy()`, làm chậm `apply_snare()`, trúng độc nhẹ (`tag = &"poison"`), bật lùi `apply_environment_knockback()`, hạt bào tử tím bay quanh `Foxy` (`SporeDebuffMotes`), chữ nổi `MIRE SPORES! Dizzy & Slow` và huy hiệu `Spore Trap · Dizzy & Slow XXs` | Debuff `3.2 s`, tốc độ còn `0.45×`, `-0.5 HP`, đẩy `7.5 m/s`, hồi `20.0 s` |

---

## Bẫy địa hình — Vùng bùn lầy (`MudZone`)

`MudZone` là **một vùng địa hình thực thụ** (không còn là vũng nhỏ cục bộ với bọt tĩnh) theo thiết kế biome *Misty Swamp* ([mud_zone.tscn](../../world/gimmick/mud/mud_zone.tscn) · [mud_zone.gd](../../world/gimmick/mud/mud_zone.gd) · [mud_anim_pool.gd](../../world/gimmick/mud/mud_anim_pool.gd) · [mud_surface.gdshader](../../world/gimmick/mud/mud_surface.gdshader)):

- **Làm chậm `-50%`, Cấm Dash (`Shift`) & Ngắt bụi đất khô:** Khi `Foxy` bước vào vùng bùn, hệ thống áp dụng `set_in_mud_by(..., true)`, `set_surface_move_modifier(..., 0.5)` và `set_dash_blocked_by(..., true)`. Nhấn `Shift` bị từ chối (`action_rejected(&"dash")`) và hiện huy hiệu `Mired · -50% · No Dash`. Đặc biệt, [run_dust_effect.gd](../../gameplay/player/effects/run_dust_effect.gd) kiểm tra `player.is_in_mud()` để **ngừng hoàn toàn khói bụi đất khô** khi chạy hoặc dừng trong bùn.
- **Vết lún dấu chân kiểu Snow/Mud Trail (`trail_map`):** Mỗi bước đi của `Foxy` khắc dấu chân trái/phải vào texture động `96×96` (`trail_map`) để shader tạo **rãnh bùn lún sâu đọng nước + gờ bùn trồi lên hai bên mép**, rồi từ từ lấp đầy trở lại sau `trail_lifetime_seconds` (`6.5 s`).
- **Animation bề mặt riêng biệt (không dùng hình bọt tĩnh):** Sử dụng nền bùn liền mạch không bọt (`Mud_Terrain_Bog.png` / `Mud_Terrain_Silt.png`) kết hợp 3 sprite-sheet frame animation (`MudAnimPool`): **bong bóng bùn sủi & vỡ (`Mud_Bubble_Sheet.png`)**, **hoạt ảnh nổ nước bùn bắn tung quanh bước chân (`Mud_Splash_Sheet.png`)**, và **vết loang bùn lan rộng (`Mud_Spread_Sheet.png`)**.
- **Chồng lấp an toàn & thoát bùn bằng `GaleBulb`:** Tất cả modifier và trạng thái `is_in_mud()` theo dõi theo `get_instance_id()` từng vùng; gió hất `GaleBulb` (`apply_environment_push()`) vẫn phóng qua bùn dù `Shift` bị khóa.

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
   - Instance `luminous_bloom.tscn`, `gale_bulb.tscn`, `mire_spore_pod.tscn` dọc lối đi trước và bên trong vùng sương.
4. **Vũng lầy (`MudZone`, đặt sát mặt đất `Y = 0`):**
   - Instance `res://world/gimmick/mud/mud_zone.tscn`, chỉnh `size` (`Vector2`), xoay Y hoặc bật `flip_h`/`flip_v`, chọn `variant` (`RANDOM` hoặc `0..3`) để tạo các vũng đa dạng dọc đường đi hay dưới màn sương.

### Bước 2 — Bảng điều chỉnh nhanh trong Inspector

#### Trên node `AmbientFogCloud` (Loại 1 — Màng gây mù + Mây tầng cao)
| Nhóm Inspector | Thuộc tính | Mặc định | Cách chỉnh |
| --- | --- | --- | --- |
| **Thickness & Density** | `fog_density` / `base_cloud_opacity` | `1.0` / `0.68` | Độ dày chung cho cả mây tầng cao, màng phủ và bụi hạt |
| **Screen Haze Layer** | `enable_screen_veil` / `screen_veil_layer` | `true` / `-1` | Bật/tắt lớp phủ toàn màn hình; `-1` nằm trên thế giới 3D nhưng dưới vignette (`0`) & HUD (`1`) |
| **Screen Haze Layer** | `screen_base_opacity` / `screen_edge_opacity` / `screen_cloud_opacity` | `0.50` / `0.92` / `0.54` | Cường độ mù phủ toàn màn hình, vành gây mù ngoại vi và độ nổi của cuộn mây trên màn hình |
| **Screen Haze Layer** | `screen_center_clarity` | `0.28` | Khoảng nhìn mờ hẹp ở tâm quanh Player (càng nhỏ càng mù) |
| **Screen Haze Layer** | `blind_only_inside_fog_zone` / `outside_screen_veil_scale` | `true` / `0.22` | Chỉ bật gây mù mạnh khi Player đi vào `DenseFogZone`; ở ngoài giữ lớp mờ dịu nhẹ (`0.22`) |
| **Screen Haze Layer** | `mist_vision_veil_scale` / `mist_vision_transition_speed` | `0.28` / `3.0` | Hệ số giảm độ mù khi đang có hiệu lực `LuminousBloom` (`1.0` để không dịu) và tốc độ chuyển |
| **Cloud Layout & Flight** | `cloud_size` / `cloud_scale` | `Vector2(10.5, 7.2)` / `1.0` | Kích thước gốc (mét) và hệ số phóng to/thu nhỏ nhanh (`0.25..4.0`) |
| **Cloud Layout & Flight** | `cloud_count` / `roam_area_size` / `hover_height_meters` | `4` / `Vector2(18, 10)` / `10.5 m` | Số đám mây, phạm vi bay và độ cao an toàn phía trên Foxy & cây `OakTree` |
| **Appearance & Particles** | `morph_speed` / `particles_per_cloud` | `0.08` / `20` | Tốc độ biến hình nhẹ của shader mây và số hạt bụi theo từng đám mây |

#### Trên node `DenseFogZone` (Loại 2 — Vùng sương dày)
| Nhóm Inspector | Thuộc tính | Mặc định | Cách chỉnh |
| --- | --- | --- | --- |
| **Zone Area** | `size` / `fog_height` / `edge_softness` | `Vector2(14, 12)` / `3.2 m` / `2.6 m` | Kích thước vùng che phủ theo X/Z, chiều cao và độ loang mềm viền ngoài |
| **Close-Range Reveal** | `require_mist_vision` | `true` | Chỉ mở đường nhìn gần khi có hiệu lực soi sương từ `LuminousBloom` (bước vào không có thì sương không tan) |
| **Close-Range Reveal** | `reveal_radius_meters` / `reveal_softness_meters` | `1.5 m` / `2.6 m` | Bán kính vòng nhìn rõ sát Player và độ chuyển tiếp mượt ra sương đặc |
| **Close-Range Reveal** | `fog_clear_speed` / `fog_regrow_speed` / `cleared_residual_opacity` | `1.35` / `1.65 m/s` / `0.22` | Tốc độ tan, tốc độ sương bò dày lại từ sương lân cận và lớp sương nhẹ giữ ở tâm |

#### Trên node `MudZone` (Vùng địa hình bùn cản bước & cấm Dash)
| Nhóm Inspector | Thuộc tính | Mặc định | Cách chỉnh |
| --- | --- | --- | --- |
| **Hazard & Terrain Shape** | `size` / `terrain_shape` / `use_ellipse_containment` | `Vector2(10.5, 6.4)` / `ORGANIC_BOG` / `true` | Kích thước vùng bùn X/Z, dáng địa hình (`ORGANIC_BOG`, `CHANNEL_BELT`, `BROAD_MARSH`) và khớp mép giẫm theo đường bờ |
| **Hazard & Terrain Shape** | `move_speed_multiplier` / `block_dash` | `0.5` / `true` | Hệ số tốc độ chạy trong bùn (`0.5` = giảm `-50%`) và bật/tắt khóa `Shift` Dash |
| **Visual & Trail Simulation** | `terrain_style` / `swirl_speed` / `sheen_strength` | `RANDOM (-1)` / `0.16` / `0.28` | Chọn nền bùn không bọt `BOG_PEAT (0)`, `WET_SILT (1)` hoặc `RANDOM`, tốc độ xô bùn nhẹ và ánh ướt |
| **Visual & Trail Simulation** | `trail_lifetime_seconds` / `animate_surface_events` | `6.5 s` / `true` | Thời gian vết lún dấu chân kiểu Snow/Mud Trail giữ lại trước khi bùn lấp đầy và bật/tắt `MudAnimPool` |

---

## Thử nghiệm và kiểm tra

- Scene mẫu có sẵn 2 loại sương, 4 vũng lầy `MudZone` và đầy đủ 3 loại thực vật đầm lầy: [fog_test.tscn](../../world/tests/fog_test.tscn) (nhấn **F6** trong Godot Editor; thử bước vào vũng bùn nhấn **Shift**, rồi chém **GaleBulb** để bật thoát).
- Bộ test headless:

```powershell
& 'C:\Program Files\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://test/fog_system_test.gd
```
