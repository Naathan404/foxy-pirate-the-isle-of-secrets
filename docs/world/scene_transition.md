# Chuyển scene

Gọi `GameManager.change_scene("res://world/.../map.tscn")` để chuyển map.
Truyền thêm ID cổng đích nếu cần chọn chỗ xuất hiện:
`GameManager.change_scene("res://world/.../map.tscn", &"from_hub")`.
Hàm trả `true` khi nhận yêu cầu, `false` nếu đang chuyển hoặc đường dẫn không phải scene.
`GameManager.respawn_at_last_rest()` dùng cùng transition để hồi sinh cạnh lửa trại nghỉ gần
nhất; xem [Trạng thái phòng và hồi sinh](../systems/room_state.md).

Luồng: dừng gameplay, đóng inventory và xóa input → fade sang overlay → đổi scene.
Tài nguyên phòng đích được tải bằng `ResourceLoader.load_threaded_request` trong lúc fade out.
Sau `SceneTree.scene_changed`, đặt Player tại marker của cổng đích nếu có ID,
đặt camera và cho các khung render/physics đầu hoàn tất dưới overlay, rồi fade in.
Nhân vật có thể di chuyển ngay khi phòng mới bắt đầu hiện ra. Inventory và yêu cầu
chuyển phòng tiếp theo vẫn bị chặn cho đến khi fade in kết thúc.
`GameManager.scene_transition_finished` phát sau khi fade in hoàn tất, kể cả khi
đổi scene thất bại và màn hình đã được mở lại. Lỗi đổi scene được ghi bằng `push_error`.

Thời gian mặc định: fade out 0,3 giây, fade in 0,35 giây. Chỉnh
`fade_out_seconds` / `fade_in_seconds` trên GameManager.

`GameManager.travel_by_waystone(scene_path, flag)` dùng cùng đường tải và giữ tiến
độ, với một nhịp tụ ánh sáng trước khi che màn hình và một nhịp đáp tại bệ đích.
Game chỉ trả điều khiển sau khi Foxy đáp. Hải đồ hiện nếu phòng đích tải lâu.
Xem cách đặt bệ và mở tuyến tại [Waystone](../systems/base_building.md#waystone).

Sau mỗi lần vào phòng, GameManager tải nền các scene mà trigger của phòng hiện tại dẫn tới
(phòng kề, kể cả phòng vừa rời) và giữ chúng tới lần chuyển sau; phòng không còn kề bị bỏ.
Bước qua cửa tới phòng đã tải xong thì không phải chờ đọc đĩa; nếu đang tải dở, transition
chờ chính lượt tải đó thay vì mở lượt mới. Với phòng `BaseRoom`, mọi cửa được khai trong
`open_exits` đều được tải trước, kể cả cửa đang bị khóa (Pico, trận boss) hoặc bị niêm phong,
để lúc cửa mở không phải đọc đĩa từ đầu. Khi thoát game, các lượt tải nền được chờ xong
để không sinh lỗi parse. Tween chạy khi pause và
không phụ thuộc `Engine.time_scale`. Overlay nằm trong autoload nên tồn tại qua scene.

## Loading Screen: hải trình trên bản đồ

`ui/scene_transition.tscn` chứa `ui/loading/loading_screen.tscn`, dùng theme, nền,
phông chữ và các mảng giấy/mực của Inventory và shop. Màn tải đầy đủ hiện ngay khi New Game,
Continue, hồi sinh hoặc đổi biome. Đi trong cùng biome chỉ dùng fade đen; nếu phòng đích
tải chưa xong sau `chart_delay_seconds` (mặc định 1,5 giây, tính từ lúc bắt đầu chuyển) thì
màn tải mới hiện dần lên, để lần chờ ngắn không bị kéo dài thêm bởi thời gian hiển thị
tối thiểu của nó.

`GameManager` gọi `begin`, `report_resources`, `prepare_arrival`, `prepare_render`,
`finish` và `end` trên `VoyageLoadingScreen`; màn hình này không đổi scene hay giữ pause.
Tiến độ đọc tài nguyên từ `ResourceLoader` chiếm 0–78% thanh, chuẩn bị cảnh là 86%,
chuẩn bị render là 95%. Chỉ báo 100% sau khi scene đã sẵn sàng. Các mốc cuối là giai đoạn
công việc, không phải phép đo số byte; thanh nội suy mượt, không chạy lùi hoặc tự tăng
trong lúc chờ đĩa. Lỗi tải quay về scene trước theo luồng có sẵn, không giả báo hoàn tất.

`VoyageChart` dùng ba PNG vẽ tay tại `assets/ui/loading/` cho đảo đi, đảo đến và thuyền
Foxy; prompt và nguồn tham chiếu ghi trong [README](../../assets/ui/loading/README.md).
Tuyến đường nét mực, vệt nước ngắn và la bàn vẫn vẽ bằng CanvasItem. Vị trí thuyền đi
theo thanh tải, không tự chạy khi tài nguyên chưa tải thêm. Alpha ảnh đảo được đọc một
lần để cắt đường ở mép bờ đi và điểm chạm đầu tiên của bờ đến; thuyền không đi xuyên đảo.

`loading_sea.gd` dùng lại sky và ba lớp wave PNG của main menu: màu trầm, sóng nhấp nhô
lệch nhịp, parallax nhiều độ sâu và bụi sáng nhẹ. Không khởi tạo rig đầy đủ của menu.
Nền, thuyền, kim la bàn và vệt nước chạy theo thời gian thực kể cả khi gameplay pause.
Giấy tips, brush tên đích và phông chữ giữ cùng Inventory/shop; thanh tải dày hơn với
màu đỏ trầm, đầu thanh có dấu la bàn nhỏ.

Màn hình căn giữa theo khung thiết kế 1280×720 và co đều theo viewport, giữ nền phủ kín.
Chỉnh `parallax_pixels`, `minimum_display_seconds` (mặc định 0,7 giây),
`progress_per_second`, `tip_interval_seconds` và `tips` trong scene LoadingScreen.
Thời gian hoạt cảnh dùng đồng hồ thực, độc lập với pause/slow motion; màn tải ẩn ngừng
process. Tên biome lấy từ `world_map.tres`, lều Silas và Main Menu có tên riêng.
Tham chiếu scene dạng `uid://` được đổi về đường dẫn trước khi tra tên; đích chưa
có tên hoặc UID không tồn tại hiện `Uncharted Waters`, không hiện mã tài nguyên.

## Chuẩn bị shader VFX

Lần chuyển đầu tiên vào biome gọi `gameplay/weapons/vfx_warmup.gd` khi màn chuyển
phòng vẫn che gameplay. Shader VFX vũ khí và Charm được render lần lượt vào
SubViewport riêng 64×64, không khởi tạo script đòn đánh, collision hoặc âm thanh.
Material được giữ trong phiên chơi; các lần chuyển tiếp theo không chạy lại.
Headless bỏ qua bước render này. Lần tải phòng đầu có thể lâu hơn, tùy GPU và
shader cache; phần chuẩn bị được dời vào lúc tải thay vì lúc tung hiệu ứng.

Đây là chuẩn bị các shader được liệt kê trong `SHADERS`, không bảo đảm bao phủ mọi
biến thể pipeline, particle hoặc VFX mới thêm. Khi thêm shader VFX spatial, bổ sung
vào danh sách nếu hiệu ứng bị giật ở lần xuất hiện đầu. Không giảm số hạt, chất lượng
hay thay đổi thời gian hiệu ứng. Pellet shotgun dùng chung material bất biến;
material hiệu ứng có màu/tiến trình riêng vẫn giữ riêng từng instance.

## Trigger chuyển map

1. Kéo `world/components/scene_change_trigger.tscn` vào map, đặt ở cửa/lối ra.
2. Đặt `Trigger Id` cho cổng này, duy nhất trong map (ví dụ `hub_to_coral`).
3. Kéo file `.tscn` của map đích vào `Destination Scene`, rồi chọn cửa trong dropdown
   `Destination Trigger Id`. Danh sách chỉ có cửa đang bật trong scene đích đã lưu.
4. Bật **Editable Children** trên instance để di chuyển node con `ExitPosition`
   (`Marker3D`) tới vị trí Foxy sẽ xuất hiện khi đi từ map khác tới cổng này.
5. Chỉnh `CollisionShape3D` → Box Shape → Size để thay đổi vùng kích hoạt.
   Dùng **Make Unique** trước khi sửa shape riêng cho một instance.
6. Foxy bước vào vùng sẽ tự chuyển map với fade. Có thể tắt bằng `Enabled`.

Với phòng kế thừa **BaseRoom**, chọn node gốc → **Exits** → bật hướng cần dùng,
rồi chọn `Destination Scene` và `Destination Trigger Id` của hướng đó ngay trên gốc phòng.
Các trường của hướng đã tắt sẽ được ẩn khỏi Inspector nhưng vẫn giữ cấu hình.
BaseRoom quản lý các trigger bên trong đường đi; sửa đích trên gốc phòng để tránh bị ghi đè.

Sau khi đổi ID hoặc bật/tắt cửa ở scene đích, **lưu scene đích** và bấm
**Refresh destination exits** ở phòng nguồn. Cảnh báo trên node chỉ ra đích bị thiếu,
cửa bị tắt hoặc ID bị trùng; ID cũ được giữ nguyên để tránh tự nối nhầm cửa khác.
Danh sách đọc dữ liệu scene đã lưu, không chạy gameplay của scene đích.

Ví dụ nối hai chiều:

| Map | Trigger Id | Destination Scene | Destination Trigger Id |
| --- | --- | --- | --- |
| Hub | `hub_to_coral` | scene Coral Valley | `coral_to_hub` |
| Coral Valley | `coral_to_hub` | scene Hub | `hub_to_coral` |

`ExitPosition` thuộc cổng **nhận**; chỉ dùng vị trí toàn cục của marker, không xoay Player.
Mặc định marker cách tâm cổng 2 đơn vị theo trục Z cục bộ; điều chỉnh theo lối đi.
Player được xóa vận tốc khi đặt vào marker. Để trống `Destination Trigger Id` sẽ giữ
spawn mặc định của map. ID không tồn tại hoặc bị trùng sẽ báo warning và giữ spawn
mặc định, transition vẫn hoàn tất. Hồi sinh không dùng ID cổng mà đặt Player tại `Spawn` của lửa trại.

Trigger chỉ dò layer PlayerBody, bỏ qua enemy, vật thể và Player đã chết.
GameManager chặn yêu cầu chuyển trùng. Đặt `ExitPosition` ở map đích ngoài vùng
trigger quay về để tránh chuyển qua lại ngay khi vừa vào map.

Kết nối thực tế của Hub (Coral, lều Silas) liệt kê tại [Bố cục Hub](hub_layout.md).

Transition chưa lưu/chuyển HP, inventory hoặc vũ khí qua map.

Kiểm tra logic bằng Godot:

```powershell
godot --headless --path . --script res://test/scene_transition_test.gd
```

Test kiểm tra đường dẫn không hợp lệ, yêu cầu trùng, chuyển khi inventory đang mở,
màn hình đen lúc đổi scene, pause/resume, reload, slow motion và chuyển liên tiếp.
Test cũng dùng va chạm vật lý của Foxy thật để kiểm tra trigger: chuyển tới map đích,
bỏ qua body khác, Player đã chết và trigger bị tắt.
Kiểm tra ID chọn đúng cổng giữa nhiều cổng, vị trí marker trong map có transform,
đặt Player trước fade in, ID bị thiếu và reload không giữ ID cũ.
Kiểm tra hình ảnh trong game bằng hồi sinh hoặc gọi API từ cổng/nút chuyển map.
