# Bố cục Hub (Castaway Cove)

Yêu cầu gốc: [hub_restructure_claude_prompt.md](../plans/hub_restructure_claude_prompt.md).
Ánh sáng và overlay: [hub_atmosphere.md](hub_atmosphere.md).

## NPC tại HUB và ý nghĩa cốt truyện

Theo [Narrative Context](../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
GDD gửi ngày 08/12/2026: HUB là nơi người chơi thấy rõ quan hệ giữa Foxy và các cư dân.
Silas giữ lý trí nhưng mắc kẹt trong tích vàng; Tortuga được giải cứu vẫn theo đuổi sự
hoàn hảo; Pico vừa muốn đồng hành vừa sợ bị bỏ lại. Mở được cửa hàng hoặc đưa NPC về
HUB không đồng nghĩa đã chữa xong chấp niệm. Lời thú nhận của Pico sau ba Ancient Key
và chia tay cuối game là tuyến truyện toàn game, chưa phải cảnh HUB đã nối.
Các vị trí, điều kiện công trình và NPC trong phần kỹ thuật bên dưới vẫn theo code hiện tại.

## Scene

| Scene | Vai trò |
| --- | --- |
| `world/biomes/hub/map/castaway_cove.tscn` | Hub trung tâm duy nhất: quảng trường, Thạch bàn, tele Hub, bảng nhiệm vụ, lửa trại, sân tập dummy và bốn tuyến đường. Kế thừa `hub_room.tscn`. Là `gameplay_scene` mặc định của menu chính. |
| `world/biomes/hub/map/silas_tent.tscn` | Khu Silas, scene riêng. Có Silas (NPC thật) và chỗ cho lều thương nhân. |
| `world/biomes/hub/map/castaway_grove.tscn` | Castaway Grove: khoảng rừng nhỏ phía nam tuyến Đông, cùng môi trường và ánh sáng với Cove. Có đúng số tài nguyên để sửa Tide Pillar (xem dưới). |
| `world/biomes/hub/legacy/room_00..10.tscn` | 11 phòng Hub cũ, giữ nguyên nội dung, không còn được nối vào luồng chơi. Chuyển khỏi `map/` để World Map không coi chúng là phòng đang dùng. Xóa khi không cần nữa. |

## Hướng và tọa độ

Camera nhìn xuống theo −Z, nên **Bắc = −Z (lên màn hình), Nam = +Z, Đông = +X, Tây = −X**.
Đơn vị mét, mặt sàn ở `y = 0`, gốc tọa độ là tâm Thạch bàn.

```text
                        Cổng Lava (0, −63) → Lava Reach
                        Trụ đá lửa (4.5, −54)
                        Sân tập: 6 dummy (z −39..−21)
Cổng Swamp (−64, 0)                                             Tide Gate (60.5, 0) · Cổng Coral (62, 0) → Coral room_00
Trụ đá cỏ (−48, −4.5) ─ Lối Silas (−33, −14) ─ QUẢNG TRƯỜNG ─ Nhà rèn + Tortuga (36, −16) ─ Trụ đá nước (52, −4.5)
                        Thạch bàn (0, 0) · Tele Hub (−16, 4.8) · Lửa trại (10, 10.6) · Bảng nhiệm vụ (6.66, −12.33)
                                                                Lối Castaway Grove (46, 6..18) → castaway_grove
Lối Xác Tàu (−13, 14..40) ← Wreckwake Shore                     Khu Madam Croak (15, 33)
                        Trụ đá gió (4.5, 50)
                        Cổng Ice (0, 63) → Ice Reach
```

Bốn tuyến đều thẳng theo trục. Các mảnh đất (quảng trường, sân tập, các đường) nối với nhau
bằng cầu đá rộng 6 m; người chơi đi liên tục trong cùng scene. Công trình nằm sát mép đường,
lối vào nhánh (nhà rèn, Silas, Madam Croak) vuông góc và ngắn.

## Kết nối chuyển scene

| Từ | Trigger Id | Đến | Trigger đích |
| --- | --- | --- | --- |
| Hub, cuối tuyến Đông (`Exits/RightPath`) | `right` | `coral_valley/map/room_00.tscn` | `left` |
| Coral `room_00`, lối Tây | `left` | `hub/map/castaway_cove.tscn` | `right` |
| Hub, nhánh Bắc của tuyến Tây (`WestRoad/SilasTentEntrance`) | `hub_to_silas` | `hub/map/silas_tent.tscn` | `down` |
| Lều Silas, lối Nam | `down` | `hub/map/castaway_cove.tscn` | `hub_to_silas` |
| Hub, nhánh Nam của tuyến Đông (`EastRoad/GrovePathEntrance`) | `grove_path` | `hub/map/castaway_grove.tscn` | `up` |
| Castaway Grove, lối Bắc (`Exits/UpPath`) | `up` | `hub/map/castaway_cove.tscn` | `grove_path` |
| Wreckwake Shore, cầu Bắc | `up` | `hub/map/castaway_cove.tscn` | `wreck_path` (`WreckPath/WreckLanding`, chỉ là điểm đến) |

**Tide Gate** (`Landmarks/TideGate`, `pillar_gate.tscn`) chặn tuyến Đông trước cửa Coral cho tới khi
Tide Pillar được sửa (3 Pebble, 5 Fiber, 3 Wood Log). Nó chỉ là rào chắn: `destination_scene`
để trống, cửa chuyển scene vẫn là `Exits/RightPath` phía sau. Foxy từ Coral về xuất hiện ở
x = 58, phía tây rào.

## Castaway Grove

Khoảng rừng 44 × 30 m, lối vào ở phía Bắc. Tài nguyên trong node `Materials` vừa đúng công thức
Tide Pillar, mỗi vật rơi chắc chắn một món (`drop_chance = 1.0`, phòng giữ cap mặc định 1,0):

| Nhóm | Số | Rơi |
| --- | --- | --- |
| `Materials/Boulders` (`coral_valley/objects/stone.tscn`, scale 1,5) | 5 | 1 Pebble |
| `Materials/Grass` (cỏ Hub cao/lớn) | 10 | 1 Fiber |
| `Materials/Trees` (thông Hub, scale 1,3) | 5 | 1 Wood Log |

Ngoài 20 vật này, Grove không có vật phá được nào khác. Viền rừng (`ForestRim`) tự mọc như ở
Cove (xem dưới): chỉ là cảnh, không va chạm, không vỡ. Nghỉ ở lửa trại hoặc chết làm tài nguyên
mọc lại như mọi vật phá được, nên người chơi không thể bị kẹt thiếu nguyên liệu. Công dụng khác
của Grove sẽ được thiết kế sau.

Ba cổng Lava, Swamp và Ice ở đầu các tuyến Bắc, Tây, Nam dẫn đến phòng checkpoint
của vùng khi người chơi sửa trụ tương ứng. Cửa Nam của mỗi phòng đưa Foxy trở lại
bên trong đúng cổng Hub. Các phòng mới có lửa trại và điểm tele có thể xây lại.
Xem [cấu hình và luồng sửa công trình](../systems/base_building.md).

## Viền rừng và bóng tối của Castaway Cove

- `ForestRim` (`ground/hub_forest_rim.gd`) đọc các chữ nhật đất của `BaseGroundTerrain` và tự
  mọc cỏ cao cùng hai hàng thông ngay ngoài mép, bằng MultiMesh. Chỉ là cảnh: không va chạm,
  không vỡ, không lưu node vào scene. Đổi đất thì viền tự theo. Cây có đất ngay phía bắc mọc
  thấp để không che nhân vật; cây càng xa mép càng tối.
- `clearings` (x, z, bán kính) giữ trống trước cổng, cửa chuyển scene và cầu tàu; thêm lối mới
  thì thêm một mục. `generation_seed` đổi cách rải. Mép quay về phía nam (giữa đất và camera)
  để trống, trừ khi bật `plant_south_edges`.
- `RoomDarkness` dùng `ground/hub_edge_darkness.gdshader`: tối dần theo khoảng cách tới mép đất
  (`start_meters`, `fade_meters`, `wobble_meters`). Danh sách chữ nhật do `ForestRim` nạp lúc
  chạy, tối đa 40.

### Sương chân cây

Material tối phải giữ `render_priority = -1`: nhân vật Spine không có trong depth texture, nên
lớp tối phải vẽ trước mọi vật trong suốt, nếu không nó tô lên Foxy theo cảnh phía sau.

`hub_edge_darkness.gdshader` còn phủ một lớp sương đen bám đất: phần thấp hơn khoảng
`base_mist_height_meters` của mọi thứ đứng ngoài mép đất chìm vào sương, ngọn cây vẫn rõ, và
thứ thấp hơn mặt sàn tan vào void (`void_depth_meters`, `void_strength`). Màu và nhịp trôi:
`mist_color`, `mist_world_size_meters`, `mist_speed`.

Castaway Grove dùng chung `HubForestRim` và shader này (`ForestRim`, `GroveDarkness`); lối Bắc
về Cove được chừa trống bằng `clearings`.

## Chức năng thực sự hoạt động

- Safe room cho toàn Hub, lều Silas và Castaway Grove (`safe_room = true`): đổi Charm ở mọi nơi trong Hub.
- Lửa trại để nghỉ, lưu game và làm điểm hồi sinh (hệ Checkpoint cũ đã bỏ).
- Master Tortuga (Craft/Forge) trước nhà rèn; Silas trong lều.
- Bảng nhiệm vụ ở mép bắc quảng trường (6.66, −12.33). Sửa bằng 100 vàng và 5 Cursed Stone.
  Mỗi rương báu rơi 1–2 viên. Bảng rút hai nhiệm vụ từ tám mục trong
  `data/quests/castaway_board.tres`. Chọn một mục để bắt đầu đếm quái bị hạ hoặc đồ vừa nhặt.
  Quay lại bảng để xem tiến độ và nhận vàng cùng nguyên liệu. Nếu túi đầy, có thể quay lại
  nhận sau. Lượt rút kế tiếp loại nhiệm vụ vừa lĩnh thưởng. Lửa trại lưu cả hai đề nghị
  hoặc nhiệm vụ đang làm. Bảng dùng phím tương tác NPC và trạng thái pause `FACILITY_MENU`.
  Trong bản debug, mở bảng khi đang làm nhiệm vụ và bấm **Debug: +1 Progress** để tăng một đơn vị.
  Khi đủ mục tiêu, bấm **Claim reward** để nhận thưởng.
- 6 training dummy giữ nguyên scene và hành vi.
- Cây cỏ phá hủy được (`world/biomes/hub/objects/foliage/*.tscn`), dùng `DestructibleProp`;
  `drop_chance = 0` như cỏ Hub cũ, không rơi đồ; cây đã phá vẫn mất khi quay lại phòng và
  mọc lại sau lần nghỉ hoặc chết ([Trạng thái phòng](../systems/room_state.md)).

## Biển chỉ đường

Hub dùng chung `hub_wayfinding_sign.tscn`: cọc gỗ nâu đậm, tấm đầu nhọn hơi lệch và
văn tự cổ hư cấu vẽ sẵn trong `assets/sprites/biomes/hub/signs/`. Không có icon ngôi sao
hay tên địa điểm viết đè lên mặt gỗ. Biển hướng camera, có depth test và không có collision.

Tên địa điểm hiện trên một tấm giấy tối phía trên biển (vẽ ở lớp giao diện nên chữ luôn nét
và cùng cỡ), mỗi dòng gồm một mũi tên vàng (`assets/ui/tutorial/guide_arrow_down.png` xoay theo
hướng) rồi tên. Tấm giấy chỉ hiện khi Foxy ở trong bán kính 8 m, trượt nhẹ và mờ dần trong 0,2 s;
ngưỡng ẩn rộng thêm 1,5 m để tránh chớp. Nó ẩn khi hội thoại, menu hoặc cutscene đang khóa điều
khiển. Chỉnh `show_radius_meters`, `hide_margin_meters`, `hint_gap_pixels` và
`hint_fade_seconds` trong Inspector. Hướng lấy từ ký tự mũi tên ở cuối dòng chữ (`↑ ↓ ← → ↗ ↘
↙ ↖`).

- Hai biển Silas/Coral trong `Landmarks` thay hoàn toàn cột placeholder cũ.
- `Wayfinding` bổ sung 10 biển ở lối đến quảng trường, bốn ngã rẽ, nhánh nhà rèn/Grove
  và trước ba cổng Lava/Swamp/Ice; các biển cuối tuyến cũng chỉ đường về quảng trường.
- Sửa `primary_text` / `secondary_text` trong Inspector để đổi lời chỉ dẫn. Để trống
  dòng phụ thì tự dùng tranh một tấm. `height_meters` chỉnh kích thước cả biển.
- Prompt và ảnh tham chiếu được ghi tại `assets/sprites/biomes/hub/signs/PROMPTS.json`.
- Nhãn chỉ đường dùng tiếng Anh: `Silas's Black Market`, `Tortuga's Forge`, `Plaza`,
  `Training Yard`, `Campfire`; tên vùng theo lời Pico là `Smithy Mountain`, `Misty Swamp`,
  `Frostwind Graveyard`, cùng `Coral Valley` và `Castaway Grove`.

## Ring của Thạch bàn

Bốn ring là biểu tượng nguyên tố vẽ tay ở giữa, bao quanh bởi quầng sương màu trong suốt.
Viền tan dần bằng alpha để hòa vào đá/cỏ phía sau; không có khung đá, đĩa nền hay viền cứng.
Giữ đường dẫn và UID cũ; không đổi điều kiện đặt chìa, vị trí, chuyển động hay hiệu ứng mở ấn.
`ice_ring.png` biểu thị **Cuồng Phong**: ba dải gió là motif chính, sương giá chỉ là nét phụ
của Nghĩa địa Gió Lạnh. Tên file cũ không đổi nguyên tố Gió thành Băng.

| Asset trong `assets/sprites/biomes/hub/stone_table/` | Motif | Byte trước → sau |
| --- | --- | --- |
| `tide_ring.png` | Sóng xanh ngọc, sương biển mờ | 86.319 → 58.719 |
| `lava_ring.png` | Lửa vàng cam, quầng hổ phách | 82.960 → 56.376 |
| `swamp_ring.png` | Chồi hai lá, sương xanh nhạt | 82.412 → 54.904 |
| `ice_ring.png` | Ba dải gió trắng, sương xanh bạc | 84.057 → 58.495 |

- Ảnh sinh **1254 × 1254** được thu về **256 × 256**, RGBA, Lanczos, bỏ metadata,
  PNG lossless. So với bộ khung đá trước đó: **335.748 → 228.494 byte**.
  Đã xem cỡ 32/48/64 px trên nền sáng/tối, cỏ và đá; giữ alpha bán trong suốt ở quầng ngoài.
- Import lossless, giữ mipmap và UID; tổng texture RGBA8 cùng mipmap khoảng **1,33 MiB**.
  `pixel_size = 0.004408594` giữ nguyên khung hiển thị **1,1286 m** của mỗi ring.
- Tạo bằng imagegen tích hợp. Prompt chung: bỏ hoàn toàn khung/đĩa nền, biểu tượng lớn
  vẽ tay ở giữa, chất màu nước, nét rõ ở cỡ nhỏ; xung quanh là sương sáng nhẹ có alpha
  bán trong suốt, tan mờ vào môi trường, ngoài cùng trong suốt hoàn toàn, không chữ/bóng.
  Biến thể: sóng xanh ngọc Thủy Triều; lửa vàng cam Tàn Lửa; hai lá xanh Thảo Mộc;
  ba dải gió trắng ngà Cuồng Phong với sương xanh bạc.

## Chỉ dành chỗ (placeholder)

`HubLandmarkPlaceholder` (`world/biomes/hub/objects/hub_landmark_placeholder.tscn`) là khối màu
bán trong suốt kèm nhãn trạng thái, dùng cho các công trình chưa có hình ảnh.

### Tàn tích lều Croak

- `Landmarks/MadamCroak` tại `(15, 0, 33)` dùng `objects/croak_hut.tscn`, mặc định là lều
  đổ nát. Có thân va chạm và bóng đổ theo đúng silhouette của trạng thái hiện tại.
- Trước khi bà Croak về, người chơi dùng phím tương tác để **Xem xét / Examine**: Foxy tự
  thoại về căn nhà cũ (Việt/Anh), xem lại được.
- Khi bà đã về (ngay sau lần gặp đầu), lều thành `BuildingSite` với
  `data/buildings/croak_hut.tres`. Sửa lều chỉ giảm 10% vàng ở cửa hàng của bà; bà đứng cạnh
  lều tại `Landmarks/CroakWitch` `(6.8, 0, 32.4)` dù lều đã sửa hay chưa. Xem
  [Bà Croak](../gameplay/npcs/madame_croak.md).
- `show_restored_art` chỉ để xem thử bản hoàn chỉnh trên tàn tích; không sửa lều.
- Sprite sheet `assets/sprites/buildings/croak_hut.png`: **1024 × 384**, hai ô **512 × 384**,
  trái đổ nát, phải hoàn chỉnh, chung chân ảnh. PNG RGBA nén lossless **408.851 byte**;
  hai ảnh sinh ban đầu tổng **3.561.823 byte** đã được dọn sau khi tích hợp bản tối ưu.
  Import lossless có mipmap, không tự chuyển sang nén VRAM: khoảng **2 MiB** texture RGBA8.
- Tạo bằng công cụ imagegen tích hợp. Prompt bản hoàn chỉnh: lều phù thủy/dược thuật vẽ tay,
  viền mực nâu, mái vải tím trầm vá ô-liu, cột gỗ và dây thừng, bàn thảo dược và nồi thuốc;
  cùng góc nhìn với lều Silas/lò rèn, nền trong suốt, không nhân vật/chữ/bóng vẽ sẵn.
  Prompt bản đổ nát: chỉnh đúng lều đó thành mái sập, cột gãy, vải rách, bàn hỏng và nồi
  nguội bị lật; giữ góc nhìn, màu sắc, bề ngang và chân ảnh, giảm chiều cao còn khoảng một nửa.

## Nền và cây cỏ

- `Environment/BaseGroundTerrain` (`HubTerrain`, `world/biomes/hub/ground/hub_terrain.gd`):
  sửa `grass_rects` / `stone_rects` (Rect2 = góc −X/−Z + kích thước, mét). Mỗi hình chữ nhật
  vừa được vẽ vừa là sàn có va chạm; BaseRoom tự dựng tường ở mép hợp của chúng. Mỗi loại
  tối đa 32 hình. Không xoay/scale node này.
- Shader `hub_terrain.gdshader` vẽ texture theo tọa độ thế giới (không lộ đường nối giữa các
  mảnh) và cắt mép rách có viền tối. Chỉnh tỉ lệ, độ rách, viền trong
  `hub_grass_terrain.tres` / `hub_stone_terrain.tres`.
- Đảo bị nguyền: nền cỏ màu ô-liu xám có mảng cỏ úa; gạch tối, nứt, sứt góc, chẻ đôi và có
  viên bị bong chỉ còn đất (tỉ lệ từng loại hư hại là hằng `SLAB_*_CHANCE` trong generator).
- Cỏ lấn đường: shader đá thay mặt đá bằng chính texture cỏ ở các mảng nhiễu (cùng tọa độ thế
  giới nên liền với thảm cỏ). Mép đường bị lấn nhiều hơn giữa đường; chỉ lấn ở nơi bên dưới có
  thảm cỏ, nên cầu đá trên khoảng không vẫn là đá. Chỉnh trong `hub_stone_terrain.tres`:
  `overgrowth_coverage` (mức phủ, 0 = tắt), `overgrowth_noise_world_size_meters` (cỡ mảng),
  `overgrowth_edge_reach_meters` / `overgrowth_edge_bias` (độ lấn từ mép). Giữ
  `overgrowth_texture_world_size_meters` bằng `texture_world_size_meters` của material cỏ để
  mảng cỏ khớp với thảm cỏ bên cạnh.
- Ảnh nền: `assets/sprites/biomes/hub/ground/` (lặp liền mạch, không vẽ cây cỏ), tạo bằng
  thủ tục từ `assets/sprites/biomes/hub/source/hub_art_generator.py` (Python + Pillow +
  NumPy). Thay PNG cùng tên bằng bản vẽ tay thì Hub tự dùng.
- Cây cỏ là tranh vẽ tay trong `assets/sprites/biomes/hub/foliage/` (mỗi cây một PNG nền
  trong suốt): 10 khóm `coastal_grass_*` và 3 cây `pine_tree_*`. Mỗi ảnh có một scene cùng
  tên trong `world/biomes/hub/objects/foliage/`. Chiều cao trong game theo nhóm: `short`
  1,2 m, `large` 1,6 m, `small` 1,8 m, `tall` 2,3 m, thông 6,2 m (Foxy khoảng 1,7 m). Cỏ đi
  xuyên qua được; thông chặn ở gốc (bán kính 0,5 m), 8 HP, đung đưa nhẹ. `pixel_size` và độ
  lệch Sprite3D tính từ khung bao thật của ảnh; khi thay ảnh khác kích thước, chỉnh lại hai
  giá trị này.
- Sprite cây cỏ vẫn xoay hẳn về camera (Billboard thường, giữ nguyên bề rộng ảnh). Hai thiết
  lập giữ thứ tự trước/sau đúng với Foxy (sprite đứng thẳng):
  - Gốc xoay ở chân cây: `Sprite3D.offset` đưa đáy phần ảnh có màu về gốc node, node đặt ở
    mặt đất. Nhờ vậy chân cây trên hình trùng vị trí va chạm thật; nếu xoay quanh tâm ảnh,
    chân cây lơ lửng phía trước gốc thật (cây 6 m lệch khoảng 1,3 m).
  - `DestructibleProp.upright_depth = true`: dùng `destructible_wind_upright.gdshader`, ghi
    độ sâu như thể sprite đứng thẳng. Không bật thì mặt phẳng nghiêng của cây cắt chéo mặt
    phẳng đứng của Foxy, khiến tai Foxy nằm trước cây còn thân bị che. Tùy chọn này tắt
    early depth test nên chỉ bật cho cây và cỏ cao.
- Hitstop khi chém cây cỏ: `DestructibleProp.hitstop_scale` (mặc định 0,3) nhân vào thời gian
  hitstop. `HitstopController` đọc giá trị này từ mục tiêu ở `request(duration, target)` và
  `request_local`. Hình nộm đặt 1,0 để vẫn thử được cảm giác đánh như với quái.
- Hiệu năng: `wind_overlay.gd` (lá và vệt gió của `RoomAtmosphere`) bỏ qua phần tử nằm ngoài
  màn hình. Trước đây nó vẽ toàn bộ phần tử trên cả vùng CameraBounds; với Hub rộng, phần
  này chiếm phần lớn thời gian mỗi khung hình (đo ở 1280×720: 56–64 FPS lên 140 FPS). Toàn bộ
  lá vẽ bằng một lệnh và toàn bộ vệt gió bằng một lệnh, thay cho hàng trăm lệnh mỗi khung.
- Ánh sáng, bóng đổ, bóng mây, đom đóm và tàn lửa: xem [hub_atmosphere.md](hub_atmosphere.md).
- Cây cỏ đặt tay trong node `Foliage` (79 cây), tránh đường lát, NPC, dummy và các cổng;
  cây thông được chừa khoảng trống rộng hơn. Lối Xác Tàu (`WreckPath`) và lối Grove
  (`GrovePathDressing`) có thêm vài khóm cỏ, cây thông và đèn lồng.
- Hướng dẫn phần 2 của Pico (lửa trại, Tide Pillar, Grove, tour công trình) dùng các điểm
  `PicoPerches`; xem [Pico](../gameplay/npcs/pico.md).

## Điểm cần xác nhận

1. Công thức tele checkpoint Coral liệt kê băng vĩnh cửu và hoa tuyết (nguyên liệu Ice) dù ghi
   dùng nguyên liệu của chính map. Giữ nguyên, chưa sửa.
2. Công thức trụ dùng một số vật liệu thuộc vùng chưa mở. Người chơi có thể mua
   các vật liệu đó từ kho hàng luân phiên của Silas trước khi đi qua cổng.
3. Khu Madam Croak đang ở phía Đông tuyến Nam.
