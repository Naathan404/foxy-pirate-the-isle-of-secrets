# Misty Swamp foliage — đồng bộ với melaleuca

**Bảng màu hiện hành:** xem [lượt đổi màu lá](misty_swamp_leaf_colors.md).
Bảng dung lượng và màu olive dưới đây ghi lại lượt đồng bộ hình dáng trước đó.

Ngày 2026-12-11. Thay 5 PNG đang được scene sử dụng trong
`assets/sprites/biomes/misty_swamp/foliage/` bằng ảnh tạo qua **imagegen built-in**.
Chuẩn phong cách là `melaleuca_tree_02.png` và `melaleuca_tree_04.png`:
line đen mảnh, mảng gouache olive/khaki, bóng rêu tối, chất giấy nhẹ, thân taupe/nâu.
Giữ riêng dáng cành, lá và kiểu rễ của từng cây; giữ nguyên bộ melaleuca.

## Asset runtime

Tất cả là PNG RGBA, không có nền, bóng đổ hoặc sương bake vào ảnh.
Các đường dẫn trong bảng tương đối với thư mục foliage trên.

| Asset | Pixel trước → sau | Byte trước | Byte sau |
| --- | --- | ---: | ---: |
| `avicennia_tree.png` | 426×607 → giữ nguyên | 485.102 | 335.211 |
| `lumnitzera_tree.png` | 541×592 → giữ nguyên | 540.529 | 386.139 |
| `sonneratia_tree.png` | 532×589 → giữ nguyên | 534.059 | 352.657 |
| `mangrove_tree_01.png` | 1024×1536 → 768×1152 | 1.918.229 | 753.154 |
| `swamp_fern.png` | 573×327 → giữ nguyên | 416.963 | 263.293 |
| **Tổng** | | **3.894.882** | **2.090.454** |

Giảm 46,3% so với ảnh thay thế; nguồn ImageGen tổng 10.267.095 byte.
Thu nhỏ LANCZOS theo tỉ lệ, giữ khoảng trống quanh silhouette, bỏ alpha nhiễu dưới
8/255, xóa RGB vô hình ở alpha 0, bỏ metadata và nén PNG lossless mức 9.
Không giảm bảng màu hoặc thêm nén mất dữ liệu vào PNG runtime.
Kích thước giữ đủ chi tiết cho billboard cây cao khoảng 5–6 m và bụi thấp trong game.

## Điểm neo và scene

Không đổi collision, scale node, vị trí cây trong phòng hoặc cấu hình gió.
Ảnh được căn bằng tâm dải chân rễ thấp nhất tới điểm neo tương ứng của scene.
Sai số căn ngang do làm tròn dưới 0,42 pixel; bốn ảnh nhỏ chừa 2 pixel dưới chân
(khoảng 0,008–0,020 m trong không gian scene).

Đước giảm canvas còn 75%, nên `mangrove_tree.tscn` đổi `offset.y` từ 742 thành
556,5 và `pixel_size` từ 0,0025 thành 0,0033333333. Kích thước khung hiển thị trong
world vẫn giữ nguyên; chân thấp nhất cách mặt đất khoảng 0,0025 m sau scale 1,5.
Scene cây đước thu hoạch kế thừa scene này và nhận cùng ảnh/thông số.

Giữ nguyên tất cả `.import`: 5 ảnh dùng `compress/mode=1` (Lossy), mipmaps bật.
PNG ít byte hơn không đồng nghĩa GPU dùng ít bộ nhớ: phần giảm số pixel đến từ
ảnh đước. Tổng ước tính RGBA8 không mipmap giảm từ 10,12 MiB còn 7,49 MiB;
nếu tính chuỗi mip đầy đủ khoảng 13,49 → 9,99 MiB, chưa đo bộ nhớ GPU thực tế.

## Kiểm tra và tham chiếu

- Đã xem từng ảnh tối ưu đúng kích thước pixel trên nền sáng/tối và bảng so với melaleuca.
- Toàn bộ viền canvas alpha bằng 0, không cắt ngọn/lá/rễ.
- Godot 4.7.2 Compatibility đã render 5 scene runtime cùng melaleuca trên ground Misty.
  Các dấu cam ở ảnh review chỉ đánh dấu origin, không được thêm vào scene game.
  Render exit 0, stderr trống; bóng và vật liệu gió hiện tại hoạt động trong bản chụp.
- Lint toàn bộ GDScript tracked (trừ addons) và script review bằng gdtoolkit 4.5.0 đạt.
  `git diff --check` đạt.
- Import 5 ảnh thành công, exit 0, nhưng editor scan vẫn báo UID
  `uid://v02r6563vw6l` không nhận diện và lỗi lưu resource đường dẫn trống;
  WorldMap có UID cũ và 2 ObjectDB leak lúc thoát. Không chỉnh tài nguyên ngoài phạm vi.
- Chưa chơi thử toàn bộ phòng, kiểm tra chuyển động gió liên tục hoặc mọi mức sương
  và ánh sáng gameplay; ảnh review dùng scene thật trong sân kiểm tra riêng.

Đầu ra tham chiếu ở `output/imagegen/misty_swamp_foliage/` (có `.gdignore`):

- `prompts.json`: toàn bộ prompt, thứ tự input là melaleuca 02, 04 rồi ảnh cây cũ.
- `sources/`: 5 ảnh ImageGen gốc; `before_revision/`: 5 ảnh trước thay thế.
- `manifest.json`: kích thước, byte, alpha bounds và sai số căn gốc.
- `style_review.png`, `native_*.png`: kiểm tra sáng/tối.
- `godot_review.png`, `render_stdout.log`, `render_stderr.log`, `import.log`.
- `prepare_assets.py` và `render_review.gd`: công cụ tái tạo bản tối ưu/review.

Ảnh nguồn lớn và bản review không nằm trong thư mục asset runtime.
