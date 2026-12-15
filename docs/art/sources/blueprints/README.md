# Blueprint icon assets

Bộ icon cho dagger, Storm Bow, Thunderpike, shotgun và Meteor Staff (15/12/2026).
Nét mực nâu trên cùng mẫu giấy da; không có chữ trong ảnh.

Runtime: `assets/sprites/items/blueprints/`. Tất cả ảnh 256 × 256, RGBA,
PNG nén không mất dữ liệu, import Godot lossless (`compress/mode=0`), không mipmap.
Texture RGBA8 không mipmap chiếm khoảng 256 KiB/icon, 1,25 MiB cho cả bộ;
đây là kích thước pixel ước tính, không phải đo VRAM trên thiết bị đích.

| Asset | PNG cũ (byte) | PNG mới (byte) |
| --- | ---: | ---: |
| dagger_blueprint.png | Chưa có | 88.248 |
| bow_blueprint.png | 1.876.622 | 85.306 |
| harpoon_blueprint.png | 2.340.923 | 82.079 |
| shotgun_blueprint.png | 1.599.954 | 84.364 |
| meteor_staff_blueprint.png | 2.566.901 | 89.632 |

Bốn ảnh cũ là 1254 × 1254. Đã thay trực tiếp, không giữ bản cũ hoặc bản thử trong
runtime. Giấy reward dùng chung và Blood Staff ngoài bộ yêu cầu vẫn có tham chiếu,
không xóa. Bản sinh gốc giữ tại thư mục đầu ra mặc định của ImageGen ngoài repository.
`shotgun_blueprint.svg` là nguồn vector chỉnh sửa được, có nhúng giấy da dùng chung;
PNG runtime được xuất qua Godot, thu nhỏ Lanczos và nén lại bằng Pillow.
`.gdignore` giữ các nguồn và ảnh review ở thư mục này ngoài import runtime.

## Kiểm chứng

- Lint 787 GDScript tracked bằng gdtoolkit 4.5.0: đạt.
- Formatter hai script sửa: đạt; kiểm tra whitespace: đạt.
- Chạy UI thật bằng Godot 4.7.2 Compatibility ở 1600 × 900: 5 icon trong danh sách,
  ảnh xem lớn cho từng món và chuyển về ảnh thành phẩm: đạt.
- Đã xem màn hình Blueprint EN/VI, shop NPC và ảnh trên nền sáng/tối ở 64/128/224 px.
- Harness tạm dùng fixture sandbox của dự án; xác nhận save thật không thay đổi.
- Runtime review thoát 0, không có SCRIPT ERROR; còn cảnh báo 2 ObjectDB instances khi thoát.
- Import toàn dự án có lỗi Spine GDExtension (không sao chép/mở được DLL) khi một editor
  khác đang mở; một lượt import khác báo UID editor cũ và lỗi lưu resource rỗng.
  Không sửa plugin, DLL hoặc thiết lập editor trong task icon.
- Chưa kiểm tra trên thiết bị di động, Web hoặc toàn bộ cinematic nhận Blueprint.

## Nguồn tạo và prompt

### Trạng thái đã chế tạo trong Inventory

Ô Blueprint của vũ khí đã sở hữu dùng `CRAFTED_BADGE` giống UI lò rèn, kèm
tooltip đã chế tạo. Box phải chuyển sang trạng thái đã chế tạo và hướng dẫn
trang bị; bản vẽ chưa chế tạo vẫn hiện nguyên liệu và vị trí lò rèn.

Đã kiểm tra UI EN/VI ở 1280 × 720, dagger có sẵn, cung chưa sở hữu, nhận cung
khi túi đang mở và quay về tab vũ khí: đạt. Save thật không đổi; runtime thoát 0,
không có SCRIPT ERROR/ERROR, còn cảnh báo 1 ObjectDB instance khi thoát.
Ảnh: `crafted_status_vi.png`, `crafted_status_en.png`. Lint 787 script tracked
và formatter hai script sửa: đạt.

Dagger, bow, harpoon, meteor_staff được tạo bằng công cụ ImageGen tích hợp.
Shotgun bị bộ lọc đầu ra của công cụ từ chối; người dùng đã đồng ý vẽ vector rồi
xuất PNG. Vector bám ảnh `assets/sprites/items/equipment/Shotgun.png`, dùng hình
ngoài của vật phẩm, không có chi tiết kỹ thuật chế tạo.

### Dagger

```text
Game asset illustration. One small square parchment crafting plan icon for the dagger in the reference. Match its distinctive zigzag silver blade and dark curved crossguard, draw them as a SIMPLE brown ink sketch on old cream paper. Hand drawn pirate adventure game art with bold clean outlines. One centered sheet with slightly torn edges and curled bottom corner, small construction marks only, no writing, no lettering, no decorative objects. Strong recognizable silhouette with minimal details, clear at 64 pixels. Parchment occupies about 85% of the square, transparent background around it. Reference image is for object shape only, do not reuse the colored illustration.
```

### Prompt chung cho ba icon tiếp theo

Ảnh tham chiếu 1: dagger mới (phong cách). Ảnh 2: vũ khí tương ứng trong
`assets/sprites/items/equipment/`. Mỗi prompt ghép đoạn chung với subject dưới đây.

```text
Game asset illustration. Create ONE square parchment crafting plan icon. Image 1 is the STYLE REFERENCE: use the SAME parchment shape, warm ivory paper, thick dark sepia ink outline, curled bottom right corner, simple crosshair construction marks, same framing and margins. Replace the dagger drawing with a SIMPLE brown ink sketch of the object in image 2 (object shape reference). Monochrome drawing only, no colored object rendering, bold clean contours, minimal hatching, recognizable at 64 pixels. Centered sheet fills about 85 percent of canvas, true transparent background outside paper. Hand drawn pirate adventure game art. No text, lettering, numbers, extra objects, ribbons, seals, compass roses, grids or watermarks. 
```

### bow

```text
Storm Bow: hooked crescent recurved limbs with pointed tips, slender grip wrapped in diagonal bands and one clearly visible taut bowstring; no arrow. Keep characteristic asymmetric curved silhouette.
```

### harpoon

```text
Thunderpike: long straight slender shaft running lower left to upper right, narrow jagged lightning-shaped spearhead, small white double-curved guard below the head and wrapped upper grip. Keep this exact spear silhouette; do not turn it into a trident.
```

### meteor_staff

```text
Meteor Staff: long straight staff diagonal lower left to upper right, wrapped lower grip, big crescent prongs cradling round cracked meteor and flame silhouette on top. Draw flame/orb as sepia outlines only. Keep a large recognizable flame head without tiny details.
```

