# Bản đồ thế giới (Worldmap)

Bản đồ nhớ tầng đang mở gần nhất trong phiên chơi: đóng khi đang xem một biome thì lần
mở tiếp theo vào lại biome đó; đóng ở tầng thế giới thì lần sau mở bản đồ tổng. Chưa từng
mở hoặc biome cũ không còn khả dụng thì mở bản đồ tổng. Lựa chọn này không ghi vào save
và được xóa khi bắt đầu game mới hoặc tải game đã lưu.

Khi dùng Waystone đã sửa, nút **Mở bản đồ dịch chuyển** mở tầng thế giới ngay trong
menu công trình. Bản đồ chỉ hiển thị các Waystone đã khám phá và có tuyến hợp lệ;
những điểm chưa khám phá hoặc chưa thể đến không được vẽ. Tầng thế giới gộp các
điểm theo đảo và hiển thị số điểm có thể đến. Chọn đảo bằng chuột hoặc phím mũi tên
và Enter để mở bản đồ vùng; chọn một điểm trên đúng phòng của nó để dịch chuyển.
Trong vùng có thể lăn chuột để phóng to và kéo để xem bản đồ. Chuột phải hoặc Esc
quay lại tầng trước; M quay lại menu công trình. Các tuyến và điều kiện sửa trụ vẫn do
`BuildingSite.destinations`, `return_to_hub` và trạng thái sửa quyết định.

Danh sách điểm hiển thị lấy từ `BuildingSite.destinations`, trạng thái sửa và các phòng
đã thăm trong `MapProgress`. Phòng đích được tải nền và kiểm tra có điểm đến hợp lệ;
menu báo đang kiểm tra và chưa cho mở bản đồ cho tới khi việc kiểm tra xong.
`travel_scene` được dùng để ghép trụ với phòng trên `world_map.tres`. Cần cập nhật
lưới phòng khi bổ sung các phòng hoặc điểm dịch chuyển mới.

Nhấn **M** (`open_world_map`) để mở bản đồ. Tầng thế giới hiện 5 biome theo hình chữ
thập; chọn một biome đã mở để zoom vào lưới phòng của nó.

| Phím | Tầng thế giới | Tầng biome |
| --- | --- | --- |
| Mũi tên / rê chuột | Chọn biome | — |
| Enter / click | Zoom vào biome | Bấm chuột trái vào phòng để ghim hoặc bỏ ghim |
| Esc / chuột phải | Đóng bản đồ | Quay lại tầng thế giới |
| M | Đóng bản đồ | Đóng bản đồ |
| Lăn chuột / kéo chuột | — | Zoom tại con trỏ (1x–4x) / kéo để di chuyển |

Có thể ghim nhiều phòng. Cờ đỏ hiện ở mép phòng đã thăm hoặc phòng liền kề
đang hiện trong sương. Bấm và thả trên cùng phòng để đổi trạng thái. Kéo từ 6 px,
cuộn, dùng chuột giữa hoặc chọn trụ dịch chuyển không đổi ghim. Mất focus hủy lần
kéo đang dở. `world_map_view.gd` quản lý thao tác bấm, kéo và thu phóng.

`MapProgress` lưu ghim theo đường dẫn scene trong `world.pinned_rooms` khi lưu game.
Save cũ mặc định không có ghim. Ghim không mở phòng, trụ hay nhiệm vụ.

Thanh hướng dẫn dưới bản đồ dùng icon phím và chuột cùng bộ màu kem/đỏ với Inventory.
`ui/world_map/world_map_hints.gd` đổi nhóm icon theo tầng thế giới hoặc biome; các nhóm
tự xuống hàng khi thiếu chiều rộng. Icon giữ cao 38 px, nhãn hành động 22 px. Các hình
mới gồm cụm phím mũi tên, Esc, con lăn và chuột trái kèm mũi tên kéo; M, Enter và hai
nút chuột tái sử dụng art hiện có.

## Thêm biome hoặc phòng mới

1. Tạo phòng trong `world/biomes/<biome_id>/map/room_XX.tscn` như các phòng hiện có
   (kế thừa `base_*_room.tscn`, đặt lối đi bằng `open_exits` và `<dir>_destination_scene`).
2. Mở `ui/world_map/world_map.tscn`, chọn node **Canvas**, nhấn
   **Sync rooms from scenes** trong Inspector. Lệnh này:
   - thêm biome mới cho mỗi thư mục có `map/*.tscn` (tên lấy từ thư mục, đặt ở ô trống
     gần Hub);
   - thêm phòng mới, xóa phòng đã bị xóa, đọc lại lối đi của mọi phòng;
   - tự xếp phòng mới cạnh phòng nối với nó theo hướng cửa;
   - lưu `world/world_map/world_map.tres` và in báo cáo ra Output (ví dụ lối đi trỏ tới
     scene không thuộc biome nào).
3. Canvas trong editor vẽ ngay kết quả, coi như mọi phòng đã thăm. Gõ `biome_id` vào
   **Editor Preview > Preview Biome Id** để xem lưới phòng của biome đó.
4. Nếu cần, chỉnh trong `world_map.tres`: tên, màu `accent`, `world_cell`, `unlock_flag`
   của biome; `cell`, `hidden`, `marker` của phòng. Sync sau đó giữ nguyên các giá trị này.

**Re-layout all rooms** xếp lại toàn bộ phòng và ghi đè `cell` đã chỉnh tay.

Sync chỉ chạy trong editor (đọc thư mục `res://`); game chỉ đọc file `.tres`.

## Dữ liệu (`world/world_map/`)

- `WorldMapData`: `biomes_root` và danh sách `BiomeMapData`.
- `BiomeMapData`: `biome_id` (trùng tên thư mục), `display_name`, `world_cell`
  (Hub ở `(0, 0)`), `accent`, `unlock_flag`, `rooms`.
- `RoomMapData`: `scene_path`, `cell` (x sang phải, y xuống dưới), `hidden`, `marker`
  (`NONE`, `CHECKPOINT`, `NPC`, `BLACK_MARKET`), `exits` (hướng → scene đích) và `safe_room` (theo
  `BaseRoom.safe_room` của scene); hai trường sau do sync ghi.
- Phòng mới lấy marker từ metadata `room_role` của scene: `Checkpoint` → checkpoint,
  `NPC...` → NPC. Phòng đã có trên bản đồ giữ marker đã chỉnh.
- Lối đi sang biome khác tạo đường nối giữa hai đảo và mũi tên màu biome kia ở cửa phòng.

Lưới là ô vuông đều, nhưng phòng nối nhau không bắt buộc nằm sát nhau: đường nối đi thẳng
ra khỏi cửa, trượt ngang dọc khe giữa các ô (chỉ gấp khúc vuông góc, không bao giờ chéo)
rồi vào phòng kia. Khi ô mong muốn đã có phòng,
sync đặt phòng mới lệch sang bên hoặc xa thêm một ô.

Riêng Hub dùng footprint có kích thước khác nhau để thể hiện diện tích: `Castaway Cove`
ở giữa rộng 3.8 × 2.8 ô, `Silas Tent` và `Castaway Grove` mỗi nhánh 1 × 1 ô, lần lượt
ở cell `(0, -2)` và `(0, 2)`. Tỉ lệ diện tích trên sơ đồ khoảng 10.6:1, không phải bản
đo địa hình. Cấu trúc này hiện cả ở đảo thu nhỏ lẫn tầng phòng, có đường nối tới Cove;
tên ba khu hiện dưới từng vùng đã khám phá trong tầng phòng.

`RoomMapData.display_size` (mặc định `Vector2.ONE`) và `display_name` (mặc định rỗng)
được cấu hình trong `world_map.tres`, giữ qua Sync thường. Canvas tính khung bao và mũi
tên ra biome theo footprint; marker giữ kích thước dễ đọc thay vì phóng theo vùng lớn.
Các phòng Coral Valley giữ kích thước ô vuông như trước. Re-layout all vẫn chủ động
xếp lại cell, nên sau thao tác đó cần đặt lại cell của hai nhánh Hub nếu muốn giữ sơ đồ này.

## Giao diện hải đồ

Bản đồ là một **hải đồ sống**, không phải lưới ô vuông:

| File | Vai trò |
| --- | --- |
| `ui/world_map/world_map_canvas.gd` | Bố cục hai tầng, input, hover, hiệu ứng hiện phòng |
| `ui/world_map/world_map_art.gd` | Hiển thị tranh địa hình; cầu dây, sương, la bàn, hải âu, ghim Foxy |
| `ui/world_map/world_map_world_layer.gd` | Tầng thế giới: đảo biome, đường biển, bảng tên |
| `ui/world_map/world_map_furniture.gd` | Khung đôi và la bàn, chú thích, thẻ thông tin khi rê chuột |
| `ui/world_map/world_map_islets.gd` | Lớp giữ lại: mỗi đảo chỉ vẽ một lần rồi di chuyển, co giãn; tuyến đường vẽ lại mỗi khung |
| `ui/world_map/world_map_sea.gdshader` | Nền biển động (node `Sea`): độ sâu, vân sáng, gợn sóng, kinh vĩ tuyến, bóng mây; trôi theo zoom/pan |

- Tầng thế giới dùng icon PNG nền trong suốt tại `assets/ui/map/regions/`, tạo bằng
  skill imagegen qua công cụ built-in, tham chiếu portrait Foxy và icon Inventory.
  Nét chibi vẽ tay, viền nâu đậm, mảng màu gọn và góc nhìn bản đồ từ trên xuống;
  tránh tranh phong cảnh phối cảnh hoặc quá nhiều chi tiết. Hub là rừng đền cổ u ám,
  không có bãi cát; bốn biome còn lại có tranh riêng theo môi trường của từng vùng.
- `BiomeMapData.map_texture` cấp tranh cho tầng thế giới và phòng đã khám phá.
  `RoomMapData.map_texture` thay tranh cho địa danh riêng; hiện Silas Tent và Grove có
  tranh riêng. Sync giữ các trường ảnh đã gán. Footprint và đường nối vẫn theo dữ liệu
  phòng; tranh minh họa môi trường, không phải bản đo địa hình.
- Tranh giữ tỉ lệ khi thu phóng, dùng mipmap và lọc tuyến tính. Không phủ thêm bãi cát
  hay vòng sóng thủ tục quanh rừng và phế tích. Đường biển vẫn có thuyền và nét đứt;
  phòng đã thăm nối bằng cầu gỗ. Các phòng hiện lần lượt, giữ sương, ghim Foxy và marker.
- Rê chuột vào đảo để xem số phòng, đang đứng ở đó hay không, lửa trại, chợ đen và các hướng đi.
- Bản đồ **không hiện số phòng hay tiến độ** (không "x / y rooms explored"), để người chơi
  không biết còn bao nhiêu chỗ chưa tìm. Dòng phụ dưới tiêu đề chỉ báo vùng khóa / chưa vẽ.
- Khi thêm biome mới, gán tranh trong `world_map.tres`. Prompt của bộ ảnh hiện tại:
  [World Map art](../../assets/ui/map/regions/README.md).

### Icon từng phòng Coral Valley

`room_00`–`room_34` chọn từ 5 PNG chung tại `assets/ui/map/coral_rooms/`, qua
`BiomeMapData.room_textures`. Icon là các mảnh đất nhỏ với đá, san hô, cọ, hồ triều
hoặc gỗ trôi; màu xám, xanh đá, tím trầm và nét cọ theo art Foxy/Inventory/shop.
Không mô tả riêng từng phòng. Hash đường dẫn scene chọn ảnh giả ngẫu nhiên cố định,
không đổi khi mở lại bản đồ, tải save hoặc sync phòng. Không cần thêm dữ liệu vào save.
`RoomMapData.map_texture` vẫn dùng được khi cần ghi đè; nếu không có pool thì dùng
tranh biome như trước. Đổi thứ tự pool có thể đổi hình được chọn cho các phòng.
Không dùng lại tranh toàn vùng cho các ô phòng. Tranh Coral Valley đầy đủ chỉ còn ở tầng
thế giới; trạng thái khám phá và đường nối không thay đổi.

Các phòng dùng pool ảnh được phóng theo `BiomeMapData.room_art_scale` so với footprint
cũ; Coral giữ mức mặc định 2,2 cho khoảng cách hai ô. `WorldMapArt.room_illustration()`
căn theo alpha của tranh, không tính viền PNG
trong suốt; bounds được cache, không đọc ảnh mỗi frame. Vì vậy phần đảo nhìn thấy lớn
hơn khoảng 3 lần, lấp bớt khoảng trống giữa các cầu nối. Vùng rê chuột dùng cùng kích
thước. Phòng chưa khám phá và footprint Hub vẫn theo bố cục cũ.

Marker `BOSS` được thêm cuối enum để giữ nguyên ID các marker cũ. Coral Valley
`room_08` dùng `assets/ui/HUD_Fox/Journey/Boss_Icon.png`, có chú thích Boss và tooltip.
Ký hiệu chỉ hiện khi phòng đã khám phá, giống các marker khác. Sync giữ marker đã gán;
phòng mới có metadata `room_role = "Boss"` được gán marker Boss tự động.

Nguồn nội dung, bảng ánh xạ và prompt: [Coral room icons](../../assets/ui/map/coral_rooms/README.md).

## Icon phòng Misty Swamp

45 phòng Misty dùng chín tranh nhỏ cùng nét với Coral: đước/rễ nổi, gốc cây mục,
ao đá rêu, tràm, lau sậy, vòm rễ, đầm sen, dương xỉ và thân cây đổ. Gán theo cảnh quan
phòng, không có cặp phòng nối trực tiếp dùng cùng hình. Phòng không nối nhau vẫn có
thể dùng chung hình. Bảng gán nằm trong manifest.

`room_art_scale = 1.35` tăng khoảng 23% so với bản thu nhỏ 1,1, cho lưới cách nhau
một ô. Tranh rộng tối đa 94,5% khoảng cách tâm phòng; `room_hover_scale = 1.04`
giữ khung khi rê chuột dưới một ô (98,28%). `room_pier_width_scale = 0.7` làm cầu
mảnh hơn để ưu tiên tranh. Coral giữ các mức mặc định 2,2 / 1,14 / 1,0.
Vùng rê chuột và sương mỏng dùng cùng kích thước tranh.
`map_texture` được gán riêng theo phòng và giữ nguyên khi Sync;
`room_textures` là pool dự phòng cho phòng mới. Cả chín PNG RGBA 256×256, tổng
527.310 byte, nén PNG lossless; import lossless, mipmaps bật, giới hạn 256 px.
Texture RGBA8 có mipmaps dùng khoảng 341 KiB mỗi ảnh trước chi phí engine.
Ảnh sinh gốc đã chọn tổng 9.040.328 byte giữ ngoài thư mục runtime, giảm khoảng 94,2%.
Các mẫu mới được cắt khoảng trống dư trước khi thu nhỏ, giữ tỉ lệ và alpha.
Prompt, bảng gán, dung lượng từng ảnh và kiểm chứng ở
[báo cáo asset](../../assets/ui/map/misty_rooms/README.md) và
[manifest](../../assets/ui/map/misty_rooms/manifest.json).

`RoomMapData.dense_fog` được Sync đọc từ node dùng script `DenseFogZone`, kể cả
scene kế thừa. Hiện phòng 05, 25, 27 có cờ này. `WorldMapArt.room_fog()` vẽ sương
mỏng trôi nhẹ trên tranh phòng đã khám phá, dưới marker; sương trang trí không tự
bật cờ. Khi thêm hoặc bỏ vùng sương dày, dùng **Sync rooms from scenes** và lưu
map resource. Không ảnh hưởng sương che phòng chưa khám phá.

Đã xem icon trên nền sáng/tối ở cỡ nhỏ, chạy lint toàn bộ GDScript tracked và render
canvas bản đồ EN/VI bằng Godot 4.7.2. Probe đối chiếu cờ sương với scene 00, 05,
11, 25, 27. Import toàn dự án còn báo UID `uid://v02r6563vw6l` không nhận diện và
resource save thiếu đường dẫn; chưa xác minh luồng mở map từ lượt chơi/save thật.

## Trạng thái hiển thị

Biome:

| Trạng thái | Điều kiện | Hiển thị | Vào được |
| --- | --- | --- | --- |
| Uncharted | Chưa có phòng | Đảo tối phủ sương, dấu `?`; tên `???` nếu Pillar chưa sửa | Không |
| Locked | Có `unlock_flag` chưa bật | Đảo tối, tên `???`, không có dòng trạng thái | Không (đảo lắc) |
| Unexplored | Mở, chưa thăm phòng nào | Đảo tối viền màu, lưới phòng tối | Có |
| Explored | Đã thăm ít nhất một phòng | Đảo màu biome | Có |

Tên vùng chỉ hiện khi Pillar mở đường đã sửa: Coral Valley dùng `built.water_pillar`,
Misty Swamp dùng `built.grass_pillar`, Smithy Mountain dùng `built.fire_pillar`,
Frostwind Graveyard dùng `built.wind_pillar`. Hub luôn có tên. Không hiện dòng
"Chưa mở" dưới đảo hoặc dòng cảnh báo khóa ở tiêu đề khi chọn vùng chưa mở.
Debug F2 mở toàn bộ bản đồ vẫn hiện tên mọi vùng để kiểm tra.

Phòng (sương mù chiến tranh): bản đồ chỉ cho người chơi biết các phòng **nối trực tiếp**
(theo bất kỳ chiều cửa nào, kể cả sang biome khác) với một phòng đã thăm.

| Trạng thái | Điều kiện | Hiển thị |
| --- | --- | --- |
| Đã thăm | Foxy đã vào | Đảo màu biome, marker, mũi tên nhấp nhô kèm tên biome ở lối đi ra |
| Chưa thăm, đã biết | Chưa vào, nhưng kề một phòng đã thăm | Bóng đảo tối trong sương cuộn, dấu `?` |
| Xa hơn | Còn lại | Không vẽ, kể cả đường nối vào |
| `hidden` chưa thăm | — | Không vẽ, không tính là phòng kề |

Đường nối chỉ vẽ khi ít nhất một đầu đã thăm và đầu kia nằm trên bản đồ. Vào phòng mới thì
vòng "đã biết" lan thêm một lớp. `WorldMapData.get_frontier_rooms(progress)` tính vòng này.
Phòng hiện tại có vòng sonar và ghim Foxy.

**Safe room** cho phép gắn, tháo và đổi bùa trong cả phòng. Phòng có Silas cũng là
safe room, kể cả khi không có lửa trại. `safe_room` mô tả quyền gameplay;
`has_campfire` mô tả lửa trại thực tế. Chỉ phòng an toàn có lửa trại mới hiện huy
hiệu ngọn lửa khi đã thăm; phòng có Silas nhưng không có lửa trại dùng riêng icon
chợ đen. Các cờ và marker chợ đen của trường hợp này lấy từ scene khi Sync nên không cần
chỉnh tay. Chú thích (Safe room, You are here, Explored, Unexplored) hiện ở góc dưới trái
ở giữa đáy hải đồ của tầng phòng. Màu chỉnh trong Inspector của Canvas và material của `Sea`.

Phòng có Silas dùng marker `BLACK_MARKET` (giá trị 3, giữ nguyên các ID marker cũ):
icon đồng xu đầu lâu lấy từ Buy của Shop qua `assets/ui/map/black_market_icon.tres`. Áp dụng
cho Coral Valley `room_19` và Hub `silas_tent`, chỉ hiện sau khi phòng đã được khám phá.
Chú thích tầng phòng có mục
`Silas / Black market`. Hai scene có metadata `room_role = "NPCSilas"`, nên Sync nhận
đúng ký hiệu khi tạo mới dữ liệu phòng. Mỗi lần Sync kiểm tra Silas và lửa trại
thực tế; phòng có Silas nhưng không có lửa trại luôn nhận marker chợ đen, kể cả
khi dữ liệu cũ đã gán checkpoint. Phòng có cả Silas và lửa trại vẫn giữ ký hiệu
checkpoint/lửa trại.

Checkpoint và huy hiệu safe room dùng nét lửa có sẵn trong bộ Charm, qua
`assets/ui/map/checkpoint_icon.tres`; không dùng hình thoi hoặc đĩa viền vàng.
Hai icon giữ đúng tỉ lệ ảnh, cắt phần trong suốt bằng AtlasTexture và có nét mực tối
mỏng để rõ trên nền phòng. Phòng checkpoint không vẽ thêm một huy hiệu lửa thứ hai.
Khi đang ở phòng có marker Silas/checkpoint, ghim Foxy đậu lên mép trên để không đè hình.

## Tiến trình và cờ cốt truyện

- `GameManager.map_progress` (`MapProgress`) giữ phòng đã thăm và phòng hiện tại. Phòng
  được ghi khi Player đăng ký với GameManager (`register_player`), dùng scene chứa Foxy,
  nên mọi cách vào phòng (trigger, Play, reload) đều được tính.
- `GameManager.set_story_flag()` / `has_story_flag()` giữ cờ cốt truyện của phiên.
  Misty Swamp mở bằng `built.grass_pillar` (xây xong Grass Pillar ở Cove, cùng cờ với
  cổng sương `SwampGate`). `smithy_mountain_open` và `frostwind_graveyard_open` chưa có hệ
  thống nào bật. Coral Valley và Hub luôn mở.
- Bản đồ chỉ **đọc** cờ. Nó không chặn lối đi trong thế giới; cổng ở Hub cần cơ chế
  gameplay riêng.
- Room đã vào và cờ nằm trong bộ nhớ; `reset_session()` (khi về menu chính) xóa
  chúng như ví vàng. Lưu ở lửa trại sẽ ghi chúng vào save, Continue khôi phục lại
  (`MapProgress.get_visited_rooms()` / `restore()`); xem [Save/Load](save_system.md).

## Pause và input

- `GameManager.State.WORLD_MAP` (thêm cuối enum), `enter_world_map()` /
  `exit_world_map()`. Pause menu và bản đồ dùng chung `_enter_menu_state()` /
  `_exit_menu_state()`.
- Không mở khi chết, `is_gameplay_input_blocked()` (hội thoại, potion wheel, Inventory),
  state khác `PLAYING` hoặc tree đang pause bởi hệ thống khác (Pause, shop, forge,
  cinematic, transition). Khi bản đồ mở, Escape không mở Pause và Tab không mở Inventory.
- Bản đồ xử lý phím ở `_unhandled_input`; phím M/Esc bị nuốt khi đang mở, zoom hoặc đóng.
  Tween bỏ qua time scale; `_exit_tree` trả chuột và state nếu scene bị thay khi đang mở.

## Thay đổi contract

- Input Map thêm `open_world_map` (phím M).
- `GameManager`: `State.WORLD_MAP`, `map_progress`, `story_flags`, `enter_world_map()`,
  `exit_world_map()`, `has_story_flag()`, `set_story_flag()`; `reset_session()` xóa thêm
  tiến trình bản đồ và cờ cốt truyện.
- `scene_exit_catalog.gd` thêm `get_room_destinations()` và `get_room_role()`.
- `gameplay/player/foxy.tscn` thêm instance `WorldMap` (layer 28).

## Debug: mở toàn bộ bản đồ

Khi chạy bằng Godot Editor, nhấn F2 → **Dịch chuyển phòng** →
**Debug: Mở toàn bộ bản đồ**, rồi nhấn M để xem. Nếu bản đồ đang mở, nó cập nhật ngay.
Mọi khu vực và phòng (kể cả phòng ẩn) đều hiển thị. Chế độ này chỉ mở phần xem
bản đồ, không cấp cờ cốt truyện hoặc mở cửa gameplay. Hiệu lực giữ khi chuyển
phòng, kết thúc khi tạo game mới hoặc nạp save; không ghi vào danh sách phòng
đã khám phá trong save. Công cụ F2 bị loại khỏi mọi bản export, kể cả debug export.
`WorldMap.refresh_progress()` cập nhật dữ liệu hiển thị khi công cụ thay đổi trạng thái.
