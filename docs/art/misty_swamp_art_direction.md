# Art direction Misty Swamp

Misty Swamp giữ chất tranh vẽ tay của Hub và Coral Valley, chuyển vật liệu chủ đạo
sang đất ẩm, rêu, rễ cây và nước đầm lầy. Ground phải làm rõ đường đi, bùn có tác
dụng gameplay và mép đất trong điều kiện sương mù.

Ground Misty đã được gắn vào cả Large, Medium, phòng dọc và phòng ngang.
Mốc bố cục để dựng art là [layout Misty hiện tại](../world/misty_swamp_layout.md):
45 phòng, 17 trung gian, 4 Gimmick ở 02, 14, 24, 28 và 24 phòng đặc thù còn lại.
Giữ nguyên các kết nối, hướng từ phải sang trái, checkpoint đầu và tuyến boss
ngoằn nghèo khi dựng art.

## Cây chủ đạo đã chốt

Kết hợp **tràm + đước** làm hai loại cây chủ đạo, có thể đặt sát nhau
thành cụm lớn để tạo rừng đầm lầy dày.

**Vai trò chính là bìa rừng không thể đi xuyên, giới hạn không gian Foxy
di chuyển.** Cây phải tạo mảng rừng liền và nhiều lớp; khoảng trống được
chủ động khoét thành đường đi và sân giao tranh. Không rải các cụm cây
trang trí rời rạc rồi để người chơi luồn qua giữa các cụm.

- **Đước** tập trung sát mép nước và các lạch thông ra biển; bộ rễ nổi
  chằng chịt tạo hình đặc trưng, gợi ý hốc giấu đồ và vật cản.
- **Tràm** tập trung sâu trong đảo, trên nền bùn cao hơn; thân sáng và cao
  giúp cảnh dễ đọc, các khoảng giữa cụm cây tạo hành lang di chuyển.
- Vùng chuyển tiếp xen hai loại cây, gốc mục và khoảng nước thoáng.
  Đặt theo mảng có mép tự nhiên, biến thiên chiều cao và sắc xanh;
  giữ các khoảng trống cần thiết để đọc nhân vật và đường đi.

### Object cây để đặt vào phòng

- `world/biomes/misty_swamp/objects/melaleuca_tree.tscn` (tràm) và
  `mangrove_tree.tscn` (đước) kế thừa `world/objects/destructible_prop.tscn`.
- Dùng hai PNG riêng trong `assets/sprites/biomes/misty_swamp/foliage/`,
  Sprite3D billboard, gió nhẹ, upright depth và bóng sprite như cây Coral.
  `pixel_size` 0,0025; tràm có scale mặc định 2, khung ảnh cao 7,68 m trước khi trừ lề alpha.
  Đước dùng scale mặc định 1,5 (75% kích thước cũ), khung ảnh cao 5,76 m;
  hình và va chạm được thu nhỏ đồng đều ngay trong scene cây đước dùng chung.
- Mỗi cây có hurtbox và collision thân riêng; đước có chân va chạm rộng hơn tràm.
  Tán không chặn di chuyển. Bản bố trí thử room 02 đã được dọn để vẽ lại.
- `max_hp = 100000`, mức cao nhất trong Inspector của DestructibleProp.
  Script riêng `misty_swamp_tree.gd` chặn trừ máu và phá bằng impact skill
  tại `_apply_damage()`, nên cây không bị phá dù người chơi đánh nhiều lần.
  Giữ phản hồi rung/flash khi bị đánh; không rơi vật phẩm.

### Ground thử đầm lầy ở room 00

Room00 hiện dùng mẫu 05 trong [bộ ground 10 mẫu](misty_swamp_wetland_set.md),
theo ảnh người dùng chọn để có bãi đất bên trong cho lửa trại. Material riêng
`world/biomes/misty_swamp/ground/misty_swamp_room_00_wet_ground.tres`
trỏ tới `assets/sprites/biomes/misty_swamp/ground/wetland_set/misty_swamp_wetland_05.png`.
42 phòng Large/Medium còn lại đã được gán ngẫu nhiên cố định từ bộ 10 mẫu.
Phòng ngang 01 và phòng dọc 22 dùng hai texture đầm lầy riêng theo tỉ lệ phòng;
xem [bảng gán](misty_swamp_ground_assignments.md).
Giữ footprint, collision và các cửa/công trình. Nước vẫn chỉ là hình vẽ trên nền.
Mục tiêu art khoảng 40% nước / 60% đất; chưa đo tỉ lệ chính xác cho từng mẫu mới.

Đã xóa 80 cây tràm để duyệt ground trước. Giữ nguyên 3.815 ô ForestPaint (ô 0,5 m),
ẩn lớp xanh, để sau này bố trí cây lại. Scene cây dùng chung vẫn giữ.
Texture được tạo bằng imagegen built-in; [prompt bộ ground hiện tại](prompts/misty_swamp_wetland_set.txt).
Đã import và xem render phối cảnh trong Godot 4.7.2, không lỗi script/resource.

### Trạng thái room 02

Đã xóa toàn bộ cây thử nghiệm, nhóm `Scenery` và `ForestBoundary` theo yêu cầu
để chuẩn bị vẽ lại vùng cây trực tiếp trong Godot. Phòng còn nền Large và
ba cửa bắc / đông / nam theo layout V2. Các scene và asset cây dùng chung vẫn giữ.
Ảnh chụp room 02 xuất trước lần dọn này không còn phản ánh trạng thái hiện tại.

Dùng [Forest Painter](forest_painter.md) để tô/tẩy vùng rừng trực tiếp trong viewport 3D,
lưu vùng theo từng scene trước khi bố trí cây lại.

## Bốn mẫu hình dạng phòng

| Mẫu | Cách dùng |
| --- | --- |
| Base Large Room | Phòng rộng, ngã rẽ hoặc phòng ngoặt cần không gian lớn; Boss, Raid lớn và thử thách cần sân rộng. |
| Base Medium Room | Phòng đánh quái và các phòng đặc thù cỡ vừa; dùng cho Mobs, Raid tiêu chuẩn hoặc content vừa diện tích. |
| Room dọc | Ngang bằng 0,75 và dọc bằng 1,5 lần Medium; có thể thêm cửa nhánh ngang theo layout. |
| Room ngang | Ngang bằng 1,5 và dọc bằng 0,75 lần Medium; có thể thêm cửa nhánh dọc theo layout. |

Hình dạng và content là hai lựa chọn riêng. Trung gian có thể dùng phòng ngang,
dọc, Medium hoặc Large tùy số cửa và hình dạng đường. Gimmick và Quiz chọn mẫu
theo diện tích thử thách. Mẫu của từng phòng xem trong layout hiện tại.

### Base scene đã tạo

Các scene nằm trong `world/biomes/misty_swamp/base_scenes/`:

- `base_medium_room.tscn` và `base_large_room.tscn` kế thừa
  `world/biomes/base/base_room.tscn`, cùng cấu trúc và kích thước nền tương ứng
  của Coral Valley. Chúng là khung trống, không có thuyền hay nội dung thử nghiệm.
- `base_vertical_room.tscn` và `base_horizontal_room.tscn` kế thừa Medium của
  Misty. Cả chiều ngang và dọc đã được tăng 1,5 lần so với bản hành lang ban đầu,
  giữ tỉ lệ hình dạng. Mỗi scene dùng một collision resource riêng, cùng nền
  hiển thị, vị trí cửa và camera bounds đã chỉnh theo mép nền mới.
- Tỉ lệ áp dụng cho mặt nền, Foxy giữ kích thước; các cửa được dời theo mức dịch
  của mép nền. Giữ bốn hướng cửa để scene con chọn `open_exits` theo map.
- Cả bốn mẫu dùng art đất ẩm và vũng nước của Misty, với material riêng theo kích
  thước. Bốn hướng path dùng cầu gỗ riêng của Misty.

### Ghép ground theo kích thước phòng

Shader giữ alpha footprint theo UV của từng phòng, đồng thời lấy RGB từ texture
mặt đất riêng. Large/Medium dùng `surface_uv_scale` cắt ảnh vuông quanh tâm theo
tỉ lệ kích thước hiển thị; vân đất và vũng nước giữ cùng kích thước thế giới.
Phòng ngang/dọc dùng ảnh chữ nhật riêng với UV (1; 1), không cắt từ ảnh Large.
Viền mực cũng được bù theo tỉ lệ này để giữ độ dày ổn định. Khi phòng lớn hơn
ảnh nguồn, UV phản chiếu phần vượt mép để tránh kéo dải màu ở rìa texture.

| Mẫu | Diện tích sàn đi được, ngang × dọc | UV của base dự phòng (ảnh vuông) | Material base |
| --- | --- | --- | --- |
| Large | 38,325 × 43,661 m | (1; 1) | `misty_swamp_large_ground.tres` |
| Medium | 32,85 × 37,424 m | (6/7; 6/7) | `misty_swamp_medium_ground.tres` |
| Dọc | 24,638 × 56,136 m | (9/14; 9/7) | `misty_swamp_vertical_ground.tres` |
| Ngang | 49,275 × 28,068 m | (9/7; 9/14) | `misty_swamp_horizontal_ground.tres` |

Các material nằm trong `world/biomes/misty_swamp/ground/`. Cả hình và va chạm
được tăng đồng bộ ở hai trục mặt đất; giữ nguyên tỉ lệ dài/rộng của từng mẫu.
Mặt hình Medium, dọc và ngang ở world Y khoảng 0,252 m, trùng mặt sàn vật lý;
cầu rộng 5 m và nhân vật giữ nguyên tỉ lệ.

Đã kiểm tra trong Godot: tỉ lệ lấy mẫu của cả bốn mẫu cho cùng kích thước ảnh
nguồn trong thế giới, mặt hình trùng độ cao collision, raycast dọc cầu và điểm
xuất hiện có sàn đỡ, đóng mở cửa hoạt động.

### Bốn hướng cầu gỗ

- Up, Right, Down, Left dùng cầu gỗ **rộng 5 m**, dài theo khoảng cách từ mép
  sàn tới cửa chuyển phòng. Mỗi cầu lấn vào sàn 1,5 m và kéo qua vùng trigger
  thêm 1 m để đường đi liên tục.
- Gỗ nâu đất ấm pha rêu ô-liu, đầu ván dài ngắn so le, sứt mòn và lệch nhẹ;
  không có khung chữ nhật bao ngoài. Không có thùng, dây, cọc hay vật cản vẽ sẵn.
- [Ảnh cầu có alpha](../../assets/sprites/biomes/misty_swamp/paths/misty_boardwalk_organic.png)
  kích thước 743 × 2117, tạo bằng ImageGen tích hợp. Shader giữ tỉ lệ ảnh theo
  kích thước thực của PlaneMesh trong thế giới: cầu ngắn lấy đoạn giữa của ảnh
  và hiện ít ván hơn, không ép cả ảnh dài vào cầu ngắn. Kích thước được suy ra
  từ đạo hàm UV/world position trong fragment, không cần cấu hình độ dài riêng
  cho từng mesh. Xoay UV ở hướng ngang để ván luôn chạy ngang bề rộng.
  Không lặp theo thế giới và không vẽ viền chữ nhật. `ALPHA_SCISSOR_THRESHOLD`
  cắt theo alpha của ảnh; các khe nhỏ giữa ván chỉ là chi tiết hình ảnh.
- Material dùng `plank_uv_min = (0.065; 0.02)` và `plank_uv_max = (0.92; 0.995)`
  để bỏ lề trong suốt quanh ảnh. PlaneMesh phần hình rộng 8 m, cho các đầu ván
  nhô tự nhiên ra hai bên; phần thân nằm trên sàn vật lý liên tục rộng 5 m.
  Bề ngang hình và sàn đi được đã tăng cùng hệ số 1,25 (từ 6,4/4 m lên 8/5 m),
  không đổi chiều dài cầu. Shader tự giữ tỉ lệ ván theo kích thước mới.
- Hình nằm tại `Exits/<Direction>Path/Boardwalk`, dùng PlaneMesh và material
  `misty_boardwalk_vertical.tres` hoặc `misty_boardwalk_horizontal.tres` trong
  `world/biomes/misty_swamp/ground/`. Sprite bến cũ được ẩn và bỏ texture.
- Hai BoxShape trong `StaticBody3D` ghép thành sàn cầu 5 m; giữ nguyên chiều dài,
  độ cao, node trigger, ID và điểm xuất hiện hiện có. `open_exits` vẫn
  điều khiển hình, va chạm và khả năng chuyển phòng.
- Medium và Large khai báo cầu riêng theo mép nền của mình; phòng dọc/ngang kế
  thừa cầu Medium cùng vị trí cửa đã dịch theo kích thước thu hẹp.
- Bản rộng 1,25 lần đã render Up ở Large 02 bằng camera gameplay, Right ở Large
  03, Down ở Medium 10, Left ở ngang 01 và Up ở dọc 07 bằng Godot 4.7.2
  Compatibility: cả năm lượt thoát mã 0, không lỗi shader/script/resource.
  Đối chiếu 16 resource BoxShape/PlaneMesh xác nhận chỉ tăng đúng 1,25 lần theo
  trục bề ngang; giữ chiều dài, độ cao, transform, trigger và liên kết phòng.
  Raycast/đi bộ chưa chạy lại sau lần tăng bề rộng. Lần import gần nhất vẫn báo
  lỗi resource còn được dùng khi thoát editor.

### Ground Large đã áp dụng

- Ảnh: [misty_swamp_large_ground_v3.png](../../assets/sprites/biomes/misty_swamp/ground/misty_swamp_large_ground_v3.png),
  1254 × 1254, tạo bằng công cụ ImageGen tích hợp.
- Bản v3 dùng đất nâu vàng xám sáng hơn, rêu xanh rõ hơn và ba vũng nước lớn thay
  cho nhiều vũng nhỏ, giảm nhiễu khi kết hợp bùn gameplay và sương. Đây là texture
  mặc định của bốn base; Large/Medium được phân bổ thêm bốn mẫu đã duyệt bên dưới.
  Bản v2 đã bỏ khỏi asset đang dùng, còn trong Git.
- Chỉ có mặt đất ẩm, các mảng rêu phẳng và vũng nước nông. Không vẽ sẵn cây, rễ,
  đá, lá rời, vật chìm dưới nước hoặc đồ trang trí; object sẽ được đặt tay.
- Giữ scale nền Large 3,5 và `pixel_size` 0,01: ảnh phủ khoảng 43,69 × 55,53 m;
  sàn đi được vẫn rộng khoảng 38,325 × 43,661 m theo collision hiện có.
- Material `world/biomes/misty_swamp/ground/misty_swamp_large_ground.tres` dùng
  shader `misty_swamp_ground.gdshader`. RGB lấy từ ảnh Misty; alpha chỉ lấy từ
  ảnh footprint Coral đang khớp khung Large. Các object và màu cát của ảnh Coral
  không được hiển thị. Viền tối và bóng mây được vẽ trong material.
- Các giá trị viền và bóng mây dùng mặc định chung trong shader; material từng
  kiểu phòng chỉ giữ texture và tỉ lệ UV riêng, tránh lưu lặp cấu hình màu.
- Mặt hình được nâng lên bằng mặt sàn va chạm, world Y khoảng 0,294 m. Lấy mặt
  sàn này làm chuẩn khi đặt chân các prop thủ công.
- Vũng nước trong ảnh là chi tiết bề mặt đi được, không tự tạo hố, vật thể hoặc
  vùng bùn giảm tốc. Bùn có tác dụng gameplay được đặt riêng ở các phòng Gimmick.
- Bản v2 đã kiểm tra render trong Godot ở camera gameplay và camera toàn phòng; shader
  không báo lỗi, texture và mask cùng 1254², mặt hình trùng độ cao collision.
- Bản v3 đã chạy riêng `room_00` bằng Godot 4.7.2 Compatibility, chụp camera
  gameplay; tiến trình thoát mã 0 và log không có lỗi script hoặc resource.

### Phân bổ texture cố định cho Large và Medium

Đã xáo một lần khi dựng map rồi lưu material trực tiếp trong scene; không có
random texture lúc chạy game, đổi phòng, tải save hoặc New Game. Các phòng dùng
bản gốc kế thừa material mặc định của base. Phân bổ này chỉ áp dụng Large/Medium;
hai phòng ngang/dọc còn lại dùng bộ riêng trong bảng bên dưới.

Sau triển khai layout V2 có 36 Large và 7 Medium. Các mẫu được gán cố định,
bao gồm 07 đổi từ dọc sang Medium, 09 đổi từ ngang sang Large và 10 phòng mới.
Hai phòng Large/Medium nối trực tiếp không dùng cùng texture. Material biến thể
dùng chung shader, mask, bóng mây và giữ đúng tỉ lệ UV của từng kích thước;
va chạm, cửa nối, camera và vị trí object không thay đổi.

| Mẫu | Texture trong `assets/sprites/biomes/misty_swamp/ground/` | Phòng Large/Medium |
| --- | --- | --- |
| Gốc v3 | `misty_swamp_large_ground_v3.png` | 02, 08, 11, 19, 25, 27, 32, 38 |
| Mẫu 1 | `misty_swamp_ground_variant_01.png` | 03, 07, 18, 20, 23, 28, 31, 36, 40, 43 |
| Mẫu 2 | `misty_swamp_ground_variant_02.png` | 04, 09, 12, 14, 26, 34, 37, 39, 41, 44 |
| Mẫu 3 | `misty_swamp_ground_variant_03.png` | 05, 13, 17, 22, 30, 33, 35, 42 |
| Mẫu 4 | `misty_swamp_ground_variant_04.png` | 06, 10, 16, 21, 24, 29 |

Đã chạy tám phòng đại diện 03, 00, 05, 06 (Large) và 23, 34, 33, 10 (Medium)
bằng Godot 4.7.2 Compatibility: cả tám thoát mã 0, không có lỗi script/resource.
Đã xem ảnh gameplay của 03 và 10; kiểm tra file xác nhận các phòng ngang/dọc,
cửa nối và vị trí object giữ nguyên. Import vẫn báo lỗi resource còn được dùng
khi thoát editor như trước; không coi bước import là kiểm tra hoàn toàn đạt.

### Texture cố định cho phòng ngang và dọc

Bốn ảnh được tạo bằng ImageGen theo cùng bảng màu nền v3. Trong layout V2 chỉ
01 còn dùng ground ngang và 15 dùng ground dọc; 07 / 09 đã chuyển sang Medium / Large.
Các ảnh ngang 2 và dọc 1 vẫn giữ làm asset dự phòng. Ground gán cố định, không random khi load map.

| Phòng | Mẫu | Texture trong `assets/sprites/biomes/misty_swamp/ground/` |
| --- | --- | --- |
| 01 | Ngang 1, hai vũng dài hai bên | `misty_swamp_horizontal_ground_variant_01.png` |
| Dự phòng (09 cũ) | Ngang 2, vũng cong và vũng bầu dục lệch nhau | `misty_swamp_horizontal_ground_variant_02.png` |
| Dự phòng (07 cũ) | Dọc 1, hai vũng dài lệch hai bên | `misty_swamp_vertical_ground_variant_01.png` |
| 15 | Dọc 2, vũng bầu dục trên và vũng cong dưới | `misty_swamp_vertical_ground_variant_02.png` |

Ảnh ngang có kích thước 1774 × 887; ảnh dọc 887 × 1774. Material cùng tên nằm ở
`world/biomes/misty_swamp/ground/`, dùng UV (1; 1) để lấy toàn bộ bố cục riêng.
Chỉ override `material_override`: giữ texture kích thước quad của Sprite3D,
transform, mask cắt nền, collision, camera, cầu và cửa nối hiện có. Các base và
material dự phòng vẫn dùng ảnh vuông để tránh ảnh hưởng phòng kế thừa khác.

Đã chạy và xem ảnh gameplay của 01, 09, 07, 15 bằng Godot 4.7.2 Compatibility:
cả bốn thoát mã 0, không có lỗi script/resource. Kiểm tra hash xác nhận toàn bộ
phòng Large/Medium và các base/material có sẵn giữ nguyên; cửa nối cũng không
đổi. Import vẫn báo lỗi resource còn được dùng lúc thoát editor như trước.

## Tham chiếu Hub và Coral

| Tham chiếu | Đặc điểm làm cơ sở |
| --- | --- |
| [Ground cỏ Hub](../../assets/sprites/biomes/hub/ground/hub_grass_ground.png) | Mảng ô-liu xám và đất úa hòa mềm, hạt nhỏ và sỏi tiết chế; phần lớn nền có độ tương phản thấp. |
| [Ground đá Hub](../../assets/sprites/biomes/hub/ground/hub_stone_ground.png) | Phiến đá xám ngả nâu, viền tối, mép sứt, đường nứt và khe đất; bề mặt ít bóng. |
| [Ground Coral 00](../../assets/sprites/biomes/coral_valley/coral_valley_room_00_ground.png) | Cát đào theo mảng mềm, đường mòn và sân trại rõ, mép ướt có viền mực không đều. |
| [Ground Coral 02](../../assets/sprites/biomes/coral_valley/coral_valley_room_02_ground.png) | Đường mòn phân nhánh, đá phẳng, hốc nước và chi tiết nhỏ ngoài đường đi chính. |

Các PNG là lớp texture. Hình ảnh trong game còn phụ thuộc cách cắt mép, ánh sáng,
bóng mây và grade. Chuẩn hình ảnh chung xem [ánh sáng Hub](../world/hub_atmosphere.md)
và [art direction Coral](coral_valley_art_direction.md).

Hub dùng texture lặp theo tọa độ thế giới, với mép rách và viền dựng bằng shader.
Coral bake phần lớn hình vẽ và đường mòn riêng cho từng phòng. Misty có thể chọn
cách dựng phù hợp với hình dạng đường; kết quả phải giữ cùng độ mềm của màu,
mật độ chi tiết và chất viền tối.

## Ngôn ngữ hình ảnh dùng chung

1. **Màu theo mảng lớn, chuyển mềm.** Vân giấy và hạt là lớp phụ, không che hình
   khối chính. Duy trì độ lớn chi tiết theo tỉ lệ thế giới và camera của game.
2. **Viền mực tối, hơi lệch và hữu cơ.** Mép đất, đá phẳng và rễ sát mặt đất có
   viền; mảng đất và rêu chuyển nhẹ hơn. Mép đất có một dải bóng để tách khỏi đầm.
3. **Bề mặt chủ yếu lì.** Ground nhận ánh sáng và lửa như Hub/Coral. Hai shader
   hiện tại dùng Lambert; Coral đặt roughness 1 và specular 0. Chỉ nước hoặc bùn
   ướt cần vài vệt sáng nhỏ để người chơi nhận ra độ ẩm.
4. **Đường đi đọc được trước chi tiết.** Màu đường nén khác vừa đủ với rêu hai bên;
   đường tới cửa đang mở phải liên tục và nhìn ra hướng. Sân checkpoint có khoảng
   trống quanh lửa giống vai trò của Coral 00.
5. **Chi tiết theo cụm.** Lá mục, sỏi, vệt rêu, rễ nhỏ và hốc nước dồn ra rìa hoặc
   quanh một mốc cảnh quan. Giữ vùng giữa và sân chiến đấu dễ đọc nhân vật, quái,
   đạn và cảnh báo.
6. **Vật có chiều cao là prop riêng.** Thân cây, gốc cây lớn, đá nổi, nấm cao, đèn
   và cầu có độ cao phải có hình riêng và va chạm phù hợp. Texture ground chỉ
   chứa vật nằm sát mặt đất: đất, lá bẹt, rêu, sỏi, rễ thấp và dấu chân.
7. **Ánh sáng thống nhất với thế giới.** Dùng hướng nắng và bóng tương thích với
   Hub/Coral, tonemap Filmic và ánh lửa ấm. Ambient có thể ngả xanh xám hơn để tạo
   cảm giác đầm lầy; giữ nhân vật và đường đi tách được khỏi nền.

## Bản sắc ground Misty

Hub là điểm nối màu gần nhất: giữ họ ô-liu xám và nâu đất, bổ sung sắc xanh rêu
lạnh, bùn sẫm và nước tù. Lấy cách phân lớp đường mòn, mép nền và chi tiết sát đất
của Coral làm tham chiếu bố cục.

Địa hình mang cảm giác rừng đầm lầy: dải đất, bìa rừng, đường rễ cây và vũng nước
đan xen. Hình dạng nền phải theo số cửa và các lần ngoặt của layout. Một dấu mốc
cảnh quan giúp nhớ ngã rẽ trên minimap; dấu mốc đó không biến phòng trung gian
thành một thử thách riêng.

### Bảng màu khởi đầu đề xuất

Các màu dưới đây là bảng màu cho Misty để thử cạnh asset Hub/Coral, không phải
màu trích chính xác từ texture tham chiếu. Cần kiểm tra lại dưới ánh sáng game.

| Vai trò | Màu |
| --- | --- |
| Đất khô | `#6B6450` |
| Đường đất nén | `#8C7C5F` |
| Rêu ô-liu | `#65704A` |
| Rêu trong bóng | `#3E4C3B` |
| Bùn hoạt động | `#403B31` |
| Nước đầm | `#394D46` |
| Viền mực | `#292A25` |
| Sương | `#A3B5AB` |
| Nhấn lửa trại | `#E6A15B` |

### Các biến thể nền

| Biến thể | Thành phần | Cách dùng |
| --- | --- | --- |
| Đất rêu | Mảng đất ẩm, rêu loang, sỏi và lá mục thưa | Nền cơ sở cho đường ngang, dọc và ngã rẽ. |
| Rễ sát đất | Rễ thấp vẽ phẳng, đất nén xen rêu | Các đoạn ngoặt hoặc bìa rừng; rễ nổi cao chuyển thành prop. |
| Bờ ướt | Đất sẫm gần mép, rêu sát nước, hốc nước nhỏ | Tạo cảm giác gần đầm; dùng dấu hiệu riêng để phân biệt bùn có tác dụng. |
| Đá cũ phủ rêu | Phiến đá nứt và sứt theo cách vẽ Hub, rêu lấn theo cụm | Mốc cảnh quan và một số sân thử thách. |
| Sân trại | Đất nén sáng hơn, vòng đá quanh lửa, khoảng trống dễ đọc | Checkpoint 00, 08, 26; mỗi sân theo các cửa của chính phòng đó. |

Biến thể nền không tự quyết định loại phòng. Phòng trung gian có thể thay hình
dạng và chất mặt đất để tạo nhịp khám phá, vẫn không có content riêng bắt buộc.

## Đọc gimmick trên nền

**Bùn gameplay:** dùng mảng sẫm liền, viền ướt rõ và vài vệt phản sáng ngắn, khác
với rêu hoặc đất ẩm bình thường. Hình thể hiện phải khớp vùng giảm tốc và khóa
Dash. Cùng dấu hiệu bùn phải mang cùng ý nghĩa giữa các phòng.

**Sương gameplay:** là lớp hiệu ứng có thể che tầm nhìn; texture nền vẫn giữ màu
và tương phản đủ để thấy đường trong phạm vi nhìn được. Sương là lớp riêng để
có thể điều chỉnh mức che; minimap và HUD vẫn đọc được.

| Phòng | Trọng tâm art |
| --- | --- |
| 02 | Lau sậy làm mốc cho hai nhánh, đường mòn dễ đọc trong sương nhẹ. |
| 14 | Phân rõ bùn hoạt động, dải rễ và bờ khô giữa ba cửa. |
| 24 | Rễ và mép đường dẫn qua khúc ngoặt khi sương dày hơn. |
| 28 | Dấu hiệu bùn vẫn nhận ra được trong sương; bờ khô tạo tuyến qua khúc ngoặt. |

## Nước nông trong Misty Swamp

- Base Large và Medium gắn sẵn `ShallowWater` và nối tới `Foxy`.
  Base Horizontal và Vertical kế thừa node này từ Medium.
- Từng room lưu mặt nạ ô 0,25 m theo tọa độ local X/Z của `ShallowWater`.
  Room 00 giữ `water_cells` gốc. Room 01–44 lưu cùng loại mặt nạ qua
  `water_cell_runs` với từng bộ ba `z, x_đầu, x_cuối` (tính cả hai đầu).
  Mặt nạ được lấy từ art, giới hạn bởi footprint và collision nền, có chừa
  vùng cầu gỗ ở lối đang mở và vùng bùn nhập môn của room 02.
  Nếu đổi art, transform nền, collision hoặc vị trí cầu, cập nhật mặt nạ của room đó.
- Component cung cấp `contains_world_point()`, `is_player_inside()` và signal
  `player_entered` / `player_exited`. Nó không sửa tốc độ, Dash hay collision.
- Room 00 đã tắt `show_player_state`. Có thể bật lại để kiểm tra ranh giới bằng
  nhãn **Trên nước** / **Trên đất** trên màn hình.
- Child `StepEffects` vẽ một vòng sóng mỗi bước trên nước, dùng pool
  cố định để tái sử dụng hiệu ứng. Đã bỏ nước bắn; không có âm thanh.
  Bán kính vòng sóng là 0,975 m (gấp 1,5 lần bản đầu); sóng được cắt theo mặt nạ nước.
- `footsteps_enabled`, `step_stride_meters`, `minimum_step_interval_seconds` và
  `foot_offset_meters` chỉnh nhịp bước. Child `StepEffects` cho chỉnh bán kính sóng
  và thời gian tan của sóng. Đứng yên, đi trên đất, ở trên không và
  teleport không phát thêm hiệu ứng; chạy và Dash vẫn giữ hành vi cũ.
- Vị trí sóng dùng API `PlayerVisual.get_foot_world_position()` chiếu chân artwork
  xuống mặt nước, tránh lệch vì gốc collider và chân nhìn thấy không cùng cao độ.
- Bật `water_motion_enabled` trong các material ground của base và material
  ground ghi đè ở từng room. Khi thay material, kiểm tra cờ này trên material mới.
  Shader ground giữ mặt nạ nước theo màu art gốc, làm trôi nhẹ chi tiết và ánh
  phản chiếu bên trong nước; bờ đất, footprint và collision không đổi.
- Chỉnh dòng trôi bằng `water_flow_velocity_meters_per_second`, độ rộng gợn bằng
  `water_wave_scale_meters`, độ xê dịch chi tiết bằng `water_distortion_uv` và độ
  sáng gợn bằng `water_sheen_strength`. Mặt nạ theo bảng màu xanh của ground Misty;
  cần kiểm tra lại nếu đổi sang art có bảng màu khác.

## Mốc dựng ground đầu tiên

Ưu tiên dựng **room 00** làm mẫu chung: cửa phải từ Hub, cửa trái vào Misty,
sân lửa trại bằng đất nén, rêu và đất ẩm ở rìa. Cây cao ở bắc và hai bên, cây
thấp ở phía gần camera để nhìn rõ Foxy. Khi mẫu này khớp phong cách Hub/Coral,
mở rộng sang một phòng trung gian nhiều cửa và room Gimmick 14 để kiểm tra độ
đọc đường và bùn.

Trước khi nhận asset, xem ground ở camera gameplay cùng Foxy, kiểm tra mép hình
khớp va chạm, mọi cửa có đường tới, chi tiết có đúng tỉ lệ, bùn có tín hiệu nhất
quán và ánh lửa không bị chìm trong grade. Đây là kiểm tra cho bước dựng asset.
