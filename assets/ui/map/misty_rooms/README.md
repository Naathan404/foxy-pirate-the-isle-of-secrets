# Misty Swamp — icon phòng

Bộ 9 hình vẽ tay cho 45 phòng. Tranh được gán riêng trong `world_map.tres`, chọn theo
cảnh quan và tránh dùng cùng hình ở hai phòng nối trực tiếp. Giữ nguyên khi Sync rooms.

## Asset runtime

Tất cả ảnh RGBA **256×256**, PNG lossless, giữ alpha. Không có ảnh sinh gốc trong
thư mục runtime. Tổng **527.310 byte** (khoảng 515 KiB), từ 9.040.328 byte ảnh nguồn
đã chọn, giảm **94,2%**. Ba ảnh cũ giữ nguyên; sáu ảnh mới cắt phần lề dư rồi thu bằng
Lanczos, giữ tỉ lệ trên canvas vuông và bỏ metadata. Quầng mờ của bản cây đổ thử đã
được loại bằng cách chọn bản sinh mới có viền sạch; bản thử không đưa vào game.

| Asset | Byte nguồn | Byte runtime |
| --- | ---: | ---: |
| `mangrove.png` — đước | 1.083.312 | 57.423 |
| `stump.png` — gốc mục | 879.005 | 47.261 |
| `pool.png` — ao đá rêu | 844.885 | 45.751 |
| `melaleuca.png` — tràm | 1.356.772 | 66.071 |
| `reeds.png` — lau sậy | 941.434 | 58.764 |
| `root_arch.png` — vòm rễ | 1.088.898 | 65.947 |
| `lotus.png` — đầm sen | 1.080.897 | 60.880 |
| `ferns.png` — dương xỉ | 1.169.808 | 73.154 |
| `fallen_log.png` — cây đổ | 595.317 | 52.059 |

Godot import dùng lossless (`compress/mode=0`), mipmaps, giới hạn 256 px và sửa viền
alpha. Texture RGBA8 có mipmaps khoảng 341 KiB/ảnh, tổng khoảng 3 MiB trước chi phí
engine. Kích thước chọn cho bản đồ thường và phóng 4×; chưa đo bộ nhớ GPU thực tế.

## Bố cục

Misty dùng `room_art_scale = 1.35`, lớn hơn khoảng 23% so với bản nhỏ 1,1. Hover tăng
nhẹ 4%, cầu nối dùng 70% độ rộng cũ. Phần khung tranh tối đa 94,5% một ô, 98,28% khi
hover, giúp giữ nét mà các nốt vẫn tách nhau. Sương riêng trên phòng 05, 25, 27 thu
theo cùng khung; marker nằm trên sương. Các thiết lập Coral giữ nguyên.

## Nguồn và kiểm chứng

Sinh bằng **ImageGen built-in**. [Manifest](manifest.json) lưu toàn bộ prompt đã chọn,
tham chiếu, crop nguồn, kích thước, dung lượng và bảng gán 45 phòng. Ba ảnh đầu tham
chiếu Coral `reef.png`; sáu ảnh mới tham chiếu `mangrove.png` trong bộ này.

Đã xem từng icon ở cỡ nhỏ trên nền sáng/tối, reimport đủ sáu ảnh mới, lint toàn bộ
GDScript tracked với gdtoolkit 4.5.0 và render canvas Godot 4.7.2 ở EN/VI, gồm trạng
thái hover. Probe xác nhận đủ 9 texture, không có cặp phòng nối nhau trùng hình và
Coral giữ art scale 2,2. Log preview có lỗi đọc certificate store của môi trường,
nhưng hoàn tất render; chưa xác minh từ save thật hoặc đo GPU trên bản export.
