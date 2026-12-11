# Misty Swamp — màu lá phân biệt với melaleuca

Ngày 2026-12-11. Chỉnh 5 ảnh bằng **imagegen built-in**, dùng từng sprite hiện tại
làm ảnh đích và yêu cầu chỉ đổi bảng màu lá. Giữ nét mảnh, mảng gouache, chất giấy,
dáng loài và màu gỗ nâu/be của bộ cây. Melaleuca 01–05 giữ nguyên màu olive vàng;
đã đối chiếu SHA-256 trước/sau cho toàn bộ 5 ảnh melaleuca.

## Asset hiện hành

Tất cả ảnh nằm tại `assets/sprites/biomes/misty_swamp/foliage/`, PNG RGBA.

| File | Màu lá | Pixel | Byte trước → sau |
| --- | --- | --- | ---: |
| `avicennia_tree.png` | Xanh bạc lạnh | 426×607 | 335.211 → 333.736 |
| `lumnitzera_tree.png` | Tím mận trầm, điểm lá đồng | 541×592 | 386.139 → 392.651 |
| `sonneratia_tree.png` | Xanh ngọc/rêu | 532×589 | 352.657 → 350.424 |
| `mangrove_tree_01.png` | Xanh lam lục trầm | 768×1152 | 753.154 → 716.086 |
| `swamp_fern.png` | Xanh rêu lạnh | 573×327 | 263.293 → 271.270 |
| **Tổng** | | | **2.090.454 → 2.064.167** |

Ảnh nguồn ImageGen tổng 9.521.710 byte, chỉ lưu trong thư mục tham chiếu.
Bản runtime giảm khoảng 78,3% so với nguồn và nhỏ hơn bản trước 26.287 byte.
Thu nhỏ LANCZOS theo tỉ lệ, nén PNG lossless mức 9, bỏ metadata/RGB vô hình;
chỉ bỏ alpha nhiễu dưới 8/255, giữ alpha khử răng cưa. Không giảm bảng màu.
Đã xem lại từng ảnh ở kích thước native trên nền sáng và tối; không có quầng nền
hoặc mép canvas bị cắt. Alpha ở cả bốn cạnh của 5 ảnh đều bằng 0.

## Kích thước và điểm neo

Giữ nguyên kích thước canvas, đường dẫn runtime, scene, `offset`, `pixel_size`,
collision và thiết lập import. Hình tối ưu được fit trong bounds alpha cũ và
căn chân rễ về cùng điểm neo; sai số làm tròn ngang tối đa 0,262 pixel.
Chi tiết nét raster do ImageGen có thể khác nhẹ, không phải phép thay màu từng
pixel trên bản cũ. Bounds ngoài sau tối ưu chênh tối đa 5 pixel so với bản trước.

Import vẫn là `compress/mode=1` (Lossy), mipmaps bật cho 5 ảnh. Không đổi kích
thước texture nên bộ nhớ GPU ước tính giữ nguyên: RGBA8 7,49 MiB không mipmap,
khoảng 9,99 MiB khi tính chuỗi mip đầy đủ; chưa đo VRAM thực tế.

## Kiểm tra Godot

Godot 4.7.2 Compatibility đã render cả 5 scene cùng melaleuca 02 trên ground Misty:
[ảnh so sánh](../../output/imagegen/misty_swamp_leaf_colors/godot_review.png).
Điểm cam là dấu origin của sân review; không thêm vào scene runtime.
Render exit 0, stderr rỗng, hình và chân cây hiển thị đúng trong lượt chụp.
Lint GDScript tracked ngoài addons và script review đạt; `git diff --check` đạt.
Import đã cập nhật 5 ảnh nhưng editor scan vẫn báo UID `uid://v02r6563vw6l`
không nhận diện/lỗi lưu resource đường dẫn trống, warning UID Chaos Collector,
WorldMap và 2 ObjectDB leak lúc thoát. Log được giữ nguyên; không sửa ngoài phạm vi.

## Nguồn và tái dựng

`output/imagegen/misty_swamp_leaf_colors/` có `.gdignore`:

- `prompts.json`: 5 prompt màu lá, mã màu và ràng buộc hình dáng/nền.
- `sources/`: 5 ảnh ImageGen gốc; `before_revision/`: ảnh trước đổi màu.
- `manifest.json`: kích thước, byte, bounds trước/sau và sai số căn gốc.
- `melaleuca_hashes_before.json`: hash kiểm tra bộ melaleuca.
- `prepare_assets.py`: tối ưu, đóng canvas và dựng bảng xem sáng/tối.
- `style_review.png`, `native_*.png`: ảnh review sau tối ưu.
- `render_review.gd`: sân review dùng các scene cây thật và ground Misty.
- `godot_review.png`, `render_stdout.log`, `render_stderr.log`, `import.log`:
  kết quả render và import.

Chưa đánh giá mọi mức sương/ánh sáng và chuyển động gió liên tục trong gameplay.
