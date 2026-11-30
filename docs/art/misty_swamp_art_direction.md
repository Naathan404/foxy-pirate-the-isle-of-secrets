# Art direction Misty Swamp

Misty Swamp giữ chất tranh vẽ tay của Hub và Coral Valley, chuyển vật liệu chủ đạo
sang đất ẩm, rêu, rễ cây và nước đầm lầy. Ground phải làm rõ đường đi, bùn có tác
dụng gameplay và mép đất trong điều kiện sương mù.

Ground Misty đã được gắn vào cả Large, Medium, phòng dọc và phòng ngang.
Mốc bố cục để dựng art là [layout Misty hiện tại](../world/misty_swamp_layout.md):
35 phòng, 14 trung gian, 4 Gimmick ở 02, 14, 24, 28 và 17 phòng đặc thù còn lại.
Giữ nguyên các kết nối, hướng từ phải sang trái, checkpoint đầu và tuyến boss
ngoằn nghèo khi dựng art.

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

Shader giữ alpha footprint theo UV của từng phòng, đồng thời lấy RGB từ phần
tương ứng của texture Large. `surface_uv_scale` cắt ảnh quanh tâm theo tỉ lệ kích
thước hiển thị; vân đất và vũng nước giữ cùng kích thước thế giới giữa các mẫu.
Viền mực cũng được bù theo tỉ lệ này để giữ độ dày ổn định. Khi phòng lớn hơn
ảnh nguồn, UV phản chiếu phần vượt mép để tránh kéo dải màu ở rìa texture.

| Mẫu | Diện tích sàn đi được, ngang × dọc | `surface_uv_scale` | Material |
| --- | --- | --- | --- |
| Large | 38,325 × 43,661 m | (1; 1) | `misty_swamp_large_ground.tres` |
| Medium | 32,85 × 37,424 m | (6/7; 6/7) | `misty_swamp_medium_ground.tres` |
| Dọc | 24,638 × 56,136 m | (9/14; 9/7) | `misty_swamp_vertical_ground.tres` |
| Ngang | 49,275 × 28,068 m | (9/7; 9/14) | `misty_swamp_horizontal_ground.tres` |

Các material nằm trong `world/biomes/misty_swamp/ground/`. Cả hình và va chạm
được tăng đồng bộ ở hai trục mặt đất; giữ nguyên tỉ lệ dài/rộng của từng mẫu.
Mặt hình Medium, dọc và ngang ở world Y khoảng 0,252 m, trùng mặt sàn vật lý;
cầu vẫn rộng 4 m và nhân vật giữ nguyên tỉ lệ.

Đã kiểm tra trong Godot: tỉ lệ lấy mẫu của cả bốn mẫu cho cùng kích thước ảnh
nguồn trong thế giới, mặt hình trùng độ cao collision, raycast dọc cầu và điểm
xuất hiện có sàn đỡ, đóng mở cửa hoạt động.

### Bốn hướng cầu gỗ

- Up, Right, Down, Left dùng cầu gỗ hẹp **rộng 4 m**, dài theo khoảng cách từ mép
  sàn tới cửa chuyển phòng. Mỗi cầu lấn vào sàn 1,5 m và kéo qua vùng trigger
  thêm 1 m để đường đi liên tục.
- Gỗ cũ ẩm màu xám nâu, có vân và đường ghép ván; khác rõ nền đất ô-liu. Không
  có thùng, dây, cọc, cây hoặc đồ trang trí vẽ sẵn. Các object được đặt tay.
- [Texture ván](../../assets/sprites/biomes/misty_swamp/paths/misty_boardwalk_planks.png)
  tạo bằng ImageGen tích hợp.
  Texture lặp theo thế giới, 2,4 m mỗi ô. Ván chạy ngang bề rộng cầu ở cả hai trục.
- Hình nằm tại `Exits/<Direction>Path/Boardwalk`, dùng PlaneMesh và material
  `misty_boardwalk_vertical.tres` hoặc `misty_boardwalk_horizontal.tres` trong
  `world/biomes/misty_swamp/ground/`. Sprite bến cũ được ẩn và bỏ texture.
- Hai BoxShape trong `StaticBody3D` ghép thành sàn cầu, khớp bề rộng và độ cao
  hình. Giữ nguyên node trigger, ID và điểm xuất hiện hiện có; `open_exits` vẫn
  điều khiển hình, va chạm và khả năng chuyển phòng.
- Medium và Large khai báo cầu riêng theo mép nền của mình; phòng dọc/ngang kế
  thừa cầu Medium cùng vị trí cửa đã dịch theo kích thước thu hẹp.
- Đã kiểm tra cả bốn mẫu bằng raycast dọc cầu, điểm xuất hiện, vách biên và đóng
  mở cửa; đã render shader trong game.

### Ground Large đã áp dụng

- Ảnh: [misty_swamp_large_ground_v3.png](../../assets/sprites/biomes/misty_swamp/ground/misty_swamp_large_ground_v3.png),
  1254 × 1254, tạo bằng công cụ ImageGen tích hợp.
- Bản v3 dùng đất nâu vàng xám sáng hơn, rêu xanh rõ hơn và ba vũng nước lớn thay
  cho nhiều vũng nhỏ, giảm nhiễu khi kết hợp bùn gameplay và sương. Cả bốn kiểu
  phòng dùng chung texture v3; bản v2 đã bỏ khỏi asset đang dùng, còn trong Git.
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

## Mốc dựng ground đầu tiên

Ưu tiên dựng **room 00** làm mẫu chung: cửa phải từ Hub, cửa trái vào Misty,
sân lửa trại bằng đất nén, rêu và đất ẩm ở rìa. Cây cao ở bắc và hai bên, cây
thấp ở phía gần camera để nhìn rõ Foxy. Khi mẫu này khớp phong cách Hub/Coral,
mở rộng sang một phòng trung gian nhiều cửa và room Gimmick 14 để kiểm tra độ
đọc đường và bùn.

Trước khi nhận asset, xem ground ở camera gameplay cùng Foxy, kiểm tra mép hình
khớp va chạm, mọi cửa có đường tới, chi tiết có đúng tỉ lệ, bùn có tín hiệu nhất
quán và ánh lửa không bị chìm trong grade. Đây là kiểm tra cho bước dựng asset.
