# Con trỏ chuột

`CursorManager` là autoload tại `core/autoload/cursor_manager.gd`, áp dụng cho cả
menu lẫn gameplay. Mọi trạng thái vẫn là mũi tên, hotspot ở `(3, 3)` trong ảnh
32 × 40 px ở mức 100%. Mặc định mới là 150% (48 × 60 px). Trong **Cài đặt → Chung**,
**Kích thước con trỏ / Cursor size** cho chọn từ 100% đến 300%, mỗi nấc 25%.
Áp dụng ngay cả khi pause; khôi phục mặc định của mục Chung trả về 150%.
Lựa chọn lưu vào `general.cursor_size_percent` trong `user://game_settings.cfg`,
tách khỏi save hành trình. Bản cài đặt cũ chưa có khóa này cũng dùng 150%.

Bộ SVG tại `assets/ui/cursor/` dùng nền trong suốt, import lossless ở 300%
(96 × 120 px), không mipmap. CursorManager tạo ảnh theo kích thước đã chọn
bằng Lanczos, giữ hotspot và hiệu ứng cùng tỉ lệ; không phóng bitmap vượt kích
thước import. Không có thay đổi Input Map, collision layer hoặc save hành trình.

- Giấy kem, viền nâu mực và vệt đỏ son: lấy bảng màu từ `inventory_menu_theme.tres`
  (`BodyLabel`, `HeadingLabel`, `MutedLabel`), nét góc cạnh hơi lệch theo icon Inventory.
- UI tương tác: mũi tên có mảng đỏ son và ngôi sao bốn cánh nhỏ.
- NPC/vật thể hiện có thể tương tác trong tầm: dấu hội thoại bằng giấy kem.
- Enemy hoặc boss còn sống: giữ mũi tên giấy kem, kèm một thanh kiếm đỏ son nhỏ.
- Nút vô hiệu hoặc đích không nhận đồ đang kéo: nâu xám và dấu gạch.
- Khi kéo đồ/bản đồ: huy hiệu la bàn hình thoi. Giữ chuột không đổi màu con trỏ
  hoặc phát hiệu ứng lặp.

UI được ưu tiên hơn đối tượng 3D phía sau. Raycast dùng lớp World, Enemy Body
và Enemy Hurtbox hiện có để nhận mục tiêu và chặn mục tiêu sau vật cản. NPC/vật
tương tác đăng ký qua `NpcInteractionArea.CURSOR_GROUP`; vùng bắt chuột bổ sung
cho vật không có collider dùng `cursor_hover_size_units` (mặc định 1,4 × 1,8 đơn vị),
tách khỏi vùng phát hiện người chơi. Chỉnh kích thước này trên instance nếu hình
vật thể khác đáng kể. Đây là vùng chữ nhật chiếu lên màn hình, không dò alpha ảnh.

Con trỏ chỉ gợi ý ngữ cảnh. Bấm chuột không tự bắt đầu hội thoại: phím tương tác,
tấn công, kéo đồ và kéo bản đồ vẫn do hệ thống hiện có xử lý.

`ui/cursor/cursor_feedback.gd` vẽ vòng bấm và vệt kéo ngắn trên
CanvasLayer. Node2D không bắt GUI input, vẫn chạy khi pause và xóa hiệu ứng khi
mất focus hoặc con trỏ bị ẩn/captured. Hiệu ứng chỉ là phản hồi, không biểu diễn
tiến độ giữ để kích hoạt một hành động. Không có hiệu ứng khi giữ chuột.

Hiệu ứng chỉ chạy `_process` và yêu cầu vẽ lại khi có vòng bấm/vệt kéo còn sống;
tự dừng sau khi chúng hết hạn, kể cả khi người chơi vẫn giữ chuột tại chỗ.
Tối đa 8 vòng bấm (0,28 giây) và 7 điểm vệt kéo (0,12 giây); dùng lại cùng một
Node2D, không tạo node, tween, particle hoặc texture cho từng lần bấm.
Ảnh được tạo khi đổi kích thước và giữ ở dạng `Image`, vì với `Texture2D` engine phải đọc
ngược ảnh từ GPU mỗi lần đổi con trỏ. Native cursor chỉ cập nhật khi đổi trạng thái và chỉ
cho shape đang hiện.

`physics/common/enable_object_picking` tắt trong `project.godot`: không script nào dùng
`input_event` hay `mouse_entered` của vật thể 3D, mà engine lại dò dưới con trỏ ở mỗi nhịp vật
lý. Vật thể mới cần nhận chuột thì dùng `NpcInteractionArea.CURSOR_GROUP` như trên.

Khi kiểm tra trực tiếp: menu chính, nút disabled, inventory kéo/thả hợp lệ và
không hợp lệ, hai tầng bản đồ, NPC trong/ngoài tầm, enemy/boss sống/chết, vật cản,
pause, chuyển scene, Alt-Tab và chế độ chuột hidden/captured. Kiểm tra ở cả EN/VI;
nhãn cài đặt và tên mức mặc định dùng catalog `menu_translations.gd`.
