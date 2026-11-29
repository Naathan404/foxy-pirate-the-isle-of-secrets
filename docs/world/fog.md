# Hệ thống sương mù (Fog System)

Tài liệu mô tả kiến trúc, đặc điểm hiển thị, business logic và **hướng dẫn setup trực tiếp trong Godot Editor** cho 2 loại sương mù (dùng cho biome như *Misty Swamp* trong [Thiết kế màn chơi](level_design.md)) tại `world/gimmick/fog/`, dựng hoàn toàn bằng **shader mây mượt** từ [fog_noise.tres](../../world/gimmick/fog/fog_noise.tres) kết hợp bụi hạt [fog_mote.png](../../assets/sprites/effects/fog/fog_mote.png).

## Tổng quan 2 loại sương mù

| Thuộc tính | Loại 1 — `AmbientFogCloud` | Loại 2 — `DenseFogZone` |
| --- | --- | --- |
| Scene / Script | [ambient_fog_cloud.tscn](../../world/gimmick/fog/ambient_fog_cloud.tscn) · [ambient_fog_cloud.gd](../../world/gimmick/fog/ambient_fog_cloud.gd) | [dense_fog_zone.tscn](../../world/gimmick/fog/dense_fog_zone.tscn) · [dense_fog_zone.gd](../../world/gimmick/fog/dense_fog_zone.gd) |
| Phạm vi áp dụng | Kết hợp **màng phủ sương toàn màn hình** (`ScreenFogVeil`, `CanvasLayer layer = -1`) và **mây bay tầng cao** (`hover_height_meters = 10.5 m`, cao hơn hẳn Foxy & cây cao `OakTree`) | Vùng cố định trong thế giới 3D (`Node3D`, đặt trực tiếp trên map) |
| Độ che khuất | Thấy được bên dưới; tạo chiều sâu mờ ảo và khó chịu nhẹ có thể chỉnh độ dày (`fog_density`) & độ lớn (`cloud_size`, `cloud_scale`) | Lõi che kín **hoàn toàn** bên dưới; lớp viền ngoài và vành quanh Player mờ mượt |
| Biến động & tan | Mây bay rất chậm & cuộn nhẹ nhàng, **không bao giờ tan** | Biến động rất nhẹ nhàng tại chỗ như khối sương nặng |
| Cơ chế khi Player lại gần | Không tan khi Player đi qua; giữ nguyên khoảng cách an toàn phía trên đầu | Bắt đầu tan **từ ngoài rìa**, tan lan dần quanh Player và kéo dày lại từ sương lân cận |
| Thay đổi kích thước | Chỉnh `cloud_count`, `cloud_size`, `cloud_scale`, `roam_area_size`, `hover_height_meters` trong Inspector | Chỉnh trực tiếp `size` (`Vector2`) và `fog_height` trong Inspector |

---

## Hướng dẫn Setup trong Godot Editor (Node nào & Chỉnh ở đâu)

### Bước 1 — Gắn vào scene màn chơi
Mở scene phòng chơi (tham khảo mẫu tại [fog_test.tscn](../../world/tests/fog_test.tscn)) và kéo/instance một hoặc cả hai scene sau vào node gốc của phòng:

1. **Sương Loại 1 (Màng phủ + Mây bay tầng cao):**
   - Instance scene `res://world/gimmick/fog/ambient_fog_cloud.tscn` -> tạo node **`AmbientFogCloud`** (`Node3D`).
   - Node này tự dựng cả **lớp phủ sương màn hình (`ScreenFogVeil` ở `layer = -1`)** lẫn **các đám mây 3D bay trên cao (`WorldClouds`)**.
   - Với camera nghiêng `-45°`, đặt vị trí node dịch nhẹ về `+Z` (ví dụ `Vector3(0, 0, 10)`) để hình chiếu các đám mây ở độ cao `10.5 m` đi ngang đúng khu vực trung tâm sân chơi.
2. **Sương Loại 2 (Vùng sương dày cố định):**
   - Instance scene `res://world/gimmick/fog/dense_fog_zone.tscn` -> tạo node **`DenseFogZone`** (`Node3D`). Có thể đặt nhiều node `DenseFogZone` cho các khu vực khác nhau và xoay tự do theo trục Y.
   - Chọn node `DenseFogZone` -> tab **Inspector** -> nhóm **Player & Debug** -> gán trường `player` tới node `Foxy` của phòng *(nếu để trống, script tự động tìm qua `GameManager.player` hoặc group `"player"`)*.

### Bước 2 — Bảng điều chỉnh nhanh trong Inspector

#### Trên node `AmbientFogCloud` (Loại 1 — Màng phủ + Mây tầng cao)
| Nhóm Inspector | Thuộc tính | Mặc định | Cách chỉnh |
| --- | --- | --- | --- |
| **Thickness & Density** | `fog_density` / `base_cloud_opacity` | `1.0` / `0.46` | Tăng/giảm độ dày chung cho cả mây tầng cao, màng phủ và bụi hạt |
| **Screen Haze Layer** | `enable_screen_veil` / `screen_veil_layer` | `true` / `-1` | Bật/tắt lớp phủ toàn màn hình; `-1` nằm trên thế giới 3D nhưng dưới vignette (`0`) & HUD (`1`) |
| **Screen Haze Layer** | `screen_base_opacity` / `screen_edge_opacity` / `screen_center_clarity` | `0.14` / `0.28` / `0.48` | Độ mờ ở giữa màn hình, rìa màn hình và độ sáng rõ quanh vùng Foxy |
| **Screen Haze Layer** | `camera_parallax_strength` / `preview_screen_veil_in_editor` | `0.18` / `false` | Độ trôi parallax theo camera và công tắc xem trước lớp phủ trong Editor |
| **Cloud Layout & Flight** | `cloud_size` / `cloud_scale` | `Vector2(10.5, 7.2)` / `1.0` | Kích thước gốc (mét) và hệ số phóng to/thu nhỏ nhanh (`0.25..4.0`) |
| **Cloud Layout & Flight** | `cloud_count` / `roam_area_size` | `3` / `Vector2(18, 10)` | Số đám mây và phạm vi bay; đặt `roam_area_size = Vector2.ZERO` để đứng yên |
| **Cloud Layout & Flight** | `hover_height_meters` | `10.5 m` | Độ cao trên không (`>= 10 m` giúp mây & hạt bay hẳn phía trên Foxy và cây cao `OakTree`) |
| **Cloud Layout & Flight** | `drift_velocity_mps` / `bob_speed_hz` | `Vector2(0.38, 0.08)` / `0.08` | Vận tốc trôi rất nhẹ và nhịp nhấp nhô chậm rãi |
| **Appearance & Particles** | `morph_speed` / `particles_per_cloud` | `0.08` / `20` | Tốc độ biến hình nhẹ nhàng của shader mây và số hạt bụi theo từng đám mây |

#### Trên node `DenseFogZone` (Loại 2 — Vùng sương dày)
| Nhóm Inspector | Thuộc tính | Mặc định | Cách chỉnh |
| --- | --- | --- | --- |
| **Zone Area** | `size` / `fog_height` | `Vector2(14, 12)` / `3.2 m` | Kích thước vùng che phủ theo X/Z và chiều cao khối sương |
| **Zone Area** | `edge_softness` | `2.6 m` | Độ loang mềm của lớp viền ngoài cùng khối sương |
| **Close-Range Reveal** | `reveal_radius_meters` | `1.5 m` | Bán kính vòng nhìn rõ sát quanh Player |
| **Close-Range Reveal** | `reveal_softness_meters` | `2.6 m` | Độ rộng và độ mờ chuyển tiếp ở viền ngoài của vòng tan sương quanh Player |
| **Close-Range Reveal** | `body_clear_radius_meters` | `0.65 m` | Lõi sát thân Foxy tan nhanh trước khi lan dần ra vành ngoài |
| **Close-Range Reveal** | `fog_clear_speed` | `1.35` | Tốc độ tan sương khi Player tiến tới hoặc bước vào |
| **Close-Range Reveal** | `fog_regrow_speed` | `1.65 m/s` | Tốc độ sương bò dày trở lại từ các vùng sương lân cận |
| **Close-Range Reveal** | `cleared_residual_opacity` | `0.22` | Độ sương mỏng tối thiểu ngay tại chân Player trước khi đậm dần ra rìa (chỉnh `0` nếu muốn tâm trong hoàn toàn) |
| **Appearance & Motion** | `density` / `churn_speed` / `puff_sway_amplitude` | `1.0` / `0.10` / `0.18 m` | Độ đặc, tốc độ cuộn rất nhẹ của shader và biên độ lắc của các cụm mây |
| **Player & Debug** | `preview_in_editor` / `preview_reveal_at_center` / `show_debug_bounds` | `true` / `false` / `true` | Xem trước sương, thử vòng tan tại tâm và hiện khung ranh giới ngay trong Editor |

---

## 1. Business Logic — Loại 1 (`AmbientFogCloud`)

1. **Kết hợp màng phủ mờ + mây tầng cao không va chạm map:**
   - **`ScreenFogVeil` ([ambient_fog_haze.gdshader](../../world/gimmick/fog/ambient_fog_haze.gdshader)):** lớp `ColorRect` đặt `MOUSE_FILTER_IGNORE` trong `CanvasLayer` (`layer = -1`) phủ sương mờ toàn màn hình, tâm thoáng hơn rìa (`screen_center_clarity = 0.48`) và trôi nhẹ theo `Camera3D`.
   - **`WorldClouds` ([ambient_fog_cloud.gdshader](../../world/gimmick/fog/ambient_fog_cloud.gdshader)):** các đám mây lớn bay chậm (`drift_velocity_mps = (0.38, 0.08)`) ở độ cao `hover_height_meters = 10.5 m` (kèm hạt `CloudMotes` giới hạn từ `10.1 m` trở lên), tách hoàn toàn khỏi `Foxy` (`~1.5 m`), `DenseFogZone` (`3.2 m`) và các vật thể cao nhất như `OakTree` (`~9.75 m` ở tỷ lệ `1.0`).
2. **Độ dày & kích thước chỉnh linh hoạt, không bao giờ tan:**
   - Hiệu ứng tồn tại liên tục suốt thời gian trong phòng; `set_fog_density()`, `set_cloud_scale()`, `set_cloud_size()`, `set_screen_veil_enabled()` cập nhật trực tiếp ngay cả lúc chạy.

---

## 2. Business Logic — Loại 2 (`DenseFogZone`)

1. **Thay đổi kích thước vùng che trực tiếp (`@tool`):**
   - Chỉnh `size`, `fog_height` hoặc `edge_softness` trong Inspector tự tái tạo tán sương, `CloudBillows`, hộp hạt và khung debug ở cả Editor lẫn runtime.
2. **Viền ngoài & vòng quanh Player mờ mềm, biến động nhẹ:**
   - **Tầng tán sương ([dense_fog_canopy.gdshader](../../world/gimmick/fog/dense_fog_canopy.gdshader)):** 6 lớp tán gợn sóng rất nhẹ (`churn_speed = 0.10`), bù hàm mũ chồng lớp (`pow(..., 2.65)` cho viền zone và `pow(..., 2.75)` + uốn sợi khói cho vành quanh Player) để vòng sương chuyển mờ rất mịn.
   - **Tầng khối mây 3D ([dense_fog_puff.gdshader](../../world/gimmick/fog/dense_fog_puff.gdshader)):** `CloudBillows` lắc nhẹ (`puff_sway_amplitude = 0.18 m`), giảm alpha sát sàn (`floor_fade`) lẫn rìa zone (`0.08`–`0.68`).
   - **Tầng bụi hạt ([dense_fog_mote.gdshader](../../world/gimmick/fog/dense_fog_mote.gdshader)):** `GPUParticles3D` giảm mật độ ở vùng đã mở.
3. **Trường sương động — Tan từ ngoài rìa, giữ lớp sương nhẹ & hồi từ sương sẵn có:**
   - Trường mật độ 2D (`_field_density` đồng bộ qua `fog_field_texture` `FORMAT_R8`) chiếu dọc tia nhìn `Camera3D` tới `Foxy` (`player_eye_height_meters = 0.9 m`).
   - **Đậm dần liên tục từ Player tới hết sương tan:** ngay tại vị trí Foxy (`r = 0`) giữ độ sương mỏng tối thiểu (`cleared_residual_opacity = 0.22`), rồi **tăng đậm dần đều** (`~22% -> 45% -> 75% -> 100%`) suốt quãng `reveal_radius_meters` (`1.5 m`) đến hết vùng chuyển `reveal_softness_meters` (`2.6 m`) mà không có bậc cắt cứng hay vùng phẳng lì; đủ để đọc rõ Foxy và mục tiêu sát bên trong khi không khí sương đặc tăng dần theo khoảng cách.
   - **Tan từ ngoài vùng collider:** khi Player tiến gần rìa trong tầm `reveal_radius_meters + reveal_softness_meters * 0.80`, mép sương phía trước bắt đầu tan trước. Signal `player_entered` / `player_exited` giữ đúng ranh giới thực `size` (+ `entry_feather_meters`).
   - **Tan dần từ Player & hồi từ sương có sẵn:** lõi `body_clear_radius_meters = 0.65 m` tan trước rồi lan ra vành `reveal_radius_meters = 1.5 m` + `reveal_softness_meters = 2.6 m` theo `fog_clear_speed = 1.35`; sau khi đi qua, vùng trống ở giữa không tự nhiên dày lên mà sương bò dần từ các vùng sương đặc xung quanh vào trong (`MIN_CREEP_SOURCE_DENSITY = 0.06`, `fog_regrow_speed = 1.65 m/s`). Zone nhỏ bị xóa sạch hoàn toàn chỉ tự nhen nhẹ lại từ viền ngoài cùng sau khi Player rời đi.

---

## 3. Thử nghiệm và kiểm tra

- Scene mẫu có sẵn cả 2 loại sương: [fog_test.tscn](../../world/tests/fog_test.tscn) (nhấn **F6** trong Godot Editor để chạy thử).
- Bộ test headless:

```powershell
& 'C:\Program Files\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://test/fog_system_test.gd
```
