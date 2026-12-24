# Điều khiển cảm ứng

Android và iOS chạy game ở chế độ ngang và tự hiện bộ điều khiển trong gameplay.
Overlay dùng viền đồng, nền tối, biểu tượng và font viết tay của HUD. Bộ điều khiển
căn theo vùng an toàn Godot trả về, cộng thêm lề 24 pixel theo hệ tọa độ viewport.
Nút uống thuốc phủ trực tiếp lên ô thuốc trong HUD.

## Thao tác trong game

| Điều khiển | Cách dùng |
| --- | --- |
| Cần trái | Kéo để di chuyển theo góc camera. Có thể giữ cần trong khi chạm nút khác. |
| Đánh / Kỹ năng | Chạm ô vũ khí để ra đòn theo hướng Foxy đang di chuyển hoặc đang nhìn. Chạm ô Chaos nhỏ khi đầy Điểm Hỗn Mang. |
| Lướt | Chạm trong khi di chuyển, hoặc lướt theo hướng Foxy đang nhìn. |
| Bùa | Ô hiện khi đã trang bị Bùa chủ động. Giữ và kéo với Bùa cần ngắm, rồi thả để dùng. |
| Thuốc / Chọn thuốc | Chạm **Thuốc** để uống. Chạm **Chọn thuốc** để mở vòng chọn, rồi chạm vào bình cần trang bị. |
| Tương tác / Tiếp tục | **Tương tác** dùng cho người và vật ở gần. **Tiếp tục** hiện khi hội thoại cho phép vừa đi vừa nghe. |
| Túi đồ / Bản đồ / Tạm dừng | Chạm để mở giao diện tương ứng. Bản đồ có nút **Quay lại** khi dùng cảm ứng. |

## Tích hợp Godot

[MobileController](../../../gameplay/player/hud/mobile_controller.gd) nằm trong scene
Foxy. Mỗi ngón tay giữ một điều khiển đến khi thả hoặc bị hủy. Script phát
`InputEventAction` cho Input Map hiện có, gồm cả cường độ của cần di chuyển.
Player, vũ khí, Bùa và menu tiếp tục xử lý các action đó theo luật gameplay.
Khi mở menu, đổi scene, ẩn HUD hoặc mất focus, overlay nhả các action đang giữ.
Các menu dùng thao tác chạm giả lập chuột của Godot. Vòng chọn thuốc xử lý chạm trực tiếp.
Controller nằm trên layer UI cao hơn Dialogic để nút **Tiếp tục** vẫn chạm được.
Khi thoại Pico đang mở trên mobile, nút Tiếp tục hiện ở ô thoại thay cho gợi ý phím.
Nút này phát cả `ui_accept` và `dialogic_default_action`, nên dùng được cho tutorial
Pico và hội thoại Dialogic. Khi hội thoại đang chạy, các nút gameplay khác ẩn để
không gửi nhầm thao tác vào Foxy.

[PlayerAttackAim](../../../gameplay/player/player_attack_aim.gd) chuyển độ lệch ngắm
so với Foxy sang điểm trên mặt phẳng gameplay. Nếu chưa đặt hướng ngắm, game dùng
hướng đang di chuyển hoặc hướng nhìn. Súng lao giữ giới hạn góc đánh hiện có.

Nhãn overlay nằm trong catalog gameplay EN/VI. Hướng dẫn của Pico dùng biến thể
cảm ứng trong catalog hội thoại cho các bước chọn thuốc, mở túi và ngắm.

## Kiểm tra

- Trên desktop, thêm `--mobile-controls` sau dấu `--` khi chạy Godot hoặc bật
  `force_visible_for_testing` trên node `MobileController` trước khi chạy scene.
  Chế độ xem thử cho phép dùng chuột để thao tác từng nút.
- Trên Android và iOS, kiểm tra cả hai chiều ngang, tai thỏ và thanh điều hướng.
  Giữ cần trái trong khi đánh hoặc Lướt rồi đổi ứng dụng để kiểm tra nhả input.
- Chạy tutorial đầu game ở EN và VI. Chọn thuốc, trang bị Dao găm, đánh bù nhìn,
  sau đó kiểm tra thêm vũ khí cần giữ nút, Bùa cần ngắm và nút Quay lại trên bản đồ.
- Repository hiện có preset Windows, Web và macOS. Để chạy trên thiết bị, tạo
  preset Android hoặc iOS trong Godot và dùng SDK, export template cùng thông tin
  ký ứng dụng của máy build. Các thư viện Spine cho hai nền tảng nằm trong `bin/`.
