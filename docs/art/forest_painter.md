# Vẽ vùng rừng trực tiếp trong Godot

Forest Painter là plugin thuộc project tại `addons/forest_painter/`, được bật trong
`project.godot`. Công cụ dùng để tô vùng đặt cây ngay trong viewport 3D bằng chuột,
giữ được góc nhìn nghiêng. Bản này đánh dấu vùng; chưa tự sinh cây hoặc collision.

## Sử dụng

1. Mở scene phòng, ví dụ `world/biomes/misty_swamp/map/room_02.tscn`, vào workspace 3D.
2. Bật **Vẽ rừng** trên thanh công cụ 3D. Công cụ tự thêm hoặc chọn node `ForestPaint`.
   Bảng **Forest Paint** bên phải có nút **Tạo / chọn vùng vẽ** và chỉnh bán kính cọ.
3. Kéo chuột trái trên nền để tô vùng xanh. Chỉnh **Bán kính cọ (m)** từ 0,5 đến 10 m.
4. Giữ **Shift** khi kéo để tẩy, hoặc bật **Tẩy** trong bảng công cụ.
5. **Ctrl+Z** hoàn tác cả nét kéo; **Ctrl+Shift+Z** làm lại theo shortcut editor mặc định.
6. Nhấn **Esc** để tắt cọ, **Ctrl+S** để lưu scene.

Khi cọ tắt, chuột trái trở lại thao tác chọn node thông thường. Chuột phải, chuột giữa,
bánh xe và Alt vẫn dành cho điều hướng viewport. Nút **Ẩn / hiện vùng xanh** giúp xem
lại nền mà không xóa vùng đã tô.

Nếu editor đã mở trước khi cài hoặc cập nhật plugin, vào
**Project → Project Settings → Plugins**, tắt rồi bật lại **Forest Painter** để nạp
giao diện mới. Không cần thay đổi autoload hay Input Map.

## Dữ liệu và cách fill cây sau khi vẽ

- Mỗi phòng có node `ForestPaint` dùng script
  `world/biomes/misty_swamp/objects/forest_paint_layer.gd`.
- `painted_cells` là `PackedVector2Array` lưu chỉ số ô nguyên `(x, z)` trong tọa độ
  local của node. Một ô rộng **0,5 m**, tâm ô ở `(index + 0,5) × 0,5 m`.
- `plane_height_meters` mặc định **0,32 m**: mặt phẳng chiếu cọ và mesh xem trước,
  không phải vị trí Y bắt buộc của gốc cây. Khi fill cần lấy cao độ nền thực tế.
- `paint_bounds` mặc định từ -64 đến 64 m trên hai trục X/Z, đủ cho các base Misty.
  Có thể chỉnh trong Inspector. Giới hạn này tránh những nét quá xa khi nhìn sát chân trời.
- Tô vùng nơi muốn có cây; để trống các cửa, đường đi, vị trí NPC và rương.
  Cọ chưa tự phát hiện nền, cầu hoặc vùng nước; có thể tô ra ngoài mép đất nếu muốn.
- Khi fill, đọc vùng đã lưu để đặt cây có seed cố định; kiểm tra nền và khoảng chừa
  trước khi tạo node. Các scene cây chung vẫn là `melaleuca_tree.tscn` và `mangrove_tree.tscn`.
- Room 00 dùng riêng cây tràm với ba scene destructible kéo thả được trong
  `world/biomes/misty_swamp/objects/`: `melaleuca_tree_small.tscn` (thân trơ còn 35%),
  `melaleuca_tree_medium.tscn` (thân trơ còn 65%) và `melaleuca_tree_large.tscn` (cây gốc).
  Ba scene kế thừa `melaleuca_tree.tscn`, giữ chung hành vi cây, hình ảnh và collision;
  tán lá và bề ngang thân giữ nguyên. Shader chỉ rút ngắn đoạn thân trơ, đồng thời
  cập nhật bóng cây; không scale riêng tại phòng.

Mesh xanh là child nội bộ không có owner, không được lưu vào scene và không được tạo
khi chạy game. Dữ liệu vùng vẽ vẫn được lưu để có thể chỉnh hoặc fill lại sau này.

## Kiểm tra

Đã kiểm tra bằng Godot 4.7.2 trong project editor tạm: gửi sự kiện chuột tô/tẩy qua
`_forward_3d_gui_input`, Undo/Redo từng nét, quyền sở hữu node, lưu/đọc lại scene và
không serialize mesh xem trước. Không lưu nét kiểm tra vào các phòng Misty.
