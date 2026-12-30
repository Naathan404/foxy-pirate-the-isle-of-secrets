# Điều khiển cảm ứng

Android và iOS chạy game ở chế độ ngang và mặc định dùng điều khiển cảm ứng; máy tính mặc
định dùng bàn phím và chuột.

Khi rebase, merge, thêm tính năng hoặc build APK, xem
[Bản mobile: bảo trì, merge và build](../../systems/mobile_version.md).

## Đổi kiểu điều khiển

**Cài đặt → Điều khiển → Kiểu điều khiển** đổi qua lại giữa **Máy tính** và **Điện thoại**,
kể cả khi đang chơi, và trang này hiện phần chỉnh của kiểu đang chọn (gán phím hoặc tùy chỉnh
nút). Chọn kiểu của thiết bị kia là **xem thử**: giao diện đổi theo nhưng phần cứng không điều
khiển được Foxy.

- Trên máy tính chọn **Điện thoại**: phím và chuột không còn di chuyển hay ra đòn; dùng chuột
  trái bấm các nút trên màn hình như ngón tay. Cách nhanh nhất để thử bố cục cảm ứng.
- Trên điện thoại chọn **Máy tính**: chỉ còn nút **Tạm dừng** để quay lại Cài đặt.

Lựa chọn lưu ở khóa `touch_controls` trong `user://game_settings.cfg`. Đối số
`-- --mobile-controls` ép máy tính khởi động ở kiểu cảm ứng.

## Bố cục mặc định

| Vị trí | Nội dung |
| --- | --- |
| Góc trái trên | Vòng HP và SP của HUD, bên cạnh là tem **18+** và cảnh báo chơi quá 180 phút. |
| Giữa mép trái | **Túi đồ**, **Bản đồ**, **Tạm dừng**; số vàng và hiệu ứng thuốc nằm bên phải chúng. |
| Góc trái dưới | Cần di chuyển. Chạm quanh đó thì cần nhảy đến dưới ngón tay. |
| Góc phải trên | Bảng mục tiêu. Chạm vào bảng để mở Túi đồ ngay trang Hải trình, đúng nhiệm vụ đang hiện. |
| Góc phải dưới | **Đánh** (biểu tượng vũ khí đang cầm), ba Bùa, kỹ năng vũ khí, **Lướt**, **Thuốc**, **Đổi thuốc** và **Tương tác** (nằm bên trái cung nút). |

Bảng mục tiêu rộng hơn bản máy tính để ít xuống dòng, và cụm nút phải không cao quá đáy bảng.
Thẻ bảng truy nã tạm ẩn khi xếp dưới bảng mục tiêu mà chạm tới vùng nút. Thẻ nhật ký mới dịch
sang trái để không đè nút Tương tác.

Lề an toàn là 24 pixel tính từ vùng an toàn Godot trả về. Tem cảnh báo ẩn khi thanh máu boss
chiếm phần trên màn hình. Mức tuổi nằm ở `AGE_RATING` trong
[mobile_age_rating.gd](../../../gameplay/player/hud/mobile_age_rating.gd); đổi nó theo mức
được cấp cho bản phát hành.

## Thao tác

| Điều khiển | Cách dùng |
| --- | --- |
| Cần di chuyển | Đặt ngón tay ở vùng góc trái dưới, cần hiện ngay tại đó; kéo để đi theo góc camera. Nhả tay thì cần về chỗ cũ. Có thể giữ cần trong khi chạm nút khác. Chạm nhanh trong vùng này (ngoài chỗ cần đang đứng) vẫn tính là chạm màn hình. Vùng nhận tay đi theo vị trí và cỡ cần đã tùy chỉnh. |
| Đánh, kỹ năng vũ khí | Chạm để ra đòn theo hướng Foxy đang đi hoặc nhìn; giữ rồi kéo để ngắm. Vòng quanh nút kỹ năng là thanh Điểm Hỗn Mang, đầy mới dùng được. |
| Bùa | Nút hiện khi ô Bùa đã mở, có số ô và thời gian hồi. |
| Bùa định hướng | Nút có vòng và bốn mũi tên. Giữ thì mở vòng kéo lớn; kéo để chọn hướng và độ xa, nhả tay mới tung. Kéo về giữa thì tung theo hướng Foxy đang nhìn. |
| Lướt | Chạm trong khi đi, hoặc lướt theo hướng Foxy đang nhìn. |
| Thuốc | Chạm để uống bình chính. |
| Đổi thuốc | Chạm để đổi hai bình đã gắn; giữ để mở vòng chọn (mở luôn khi ô phụ còn trống). |
| Tương tác | Chỉ hiện khi có người hoặc vật trong tầm, ghi đúng tên hành động. |
| Chạm vào chỗ trống | Qua câu thoại; khi không có thoại thì tương tác với thứ trong tầm. |

Trong đoạn thoại chặn di chuyển, mọi nút ẩn để thao tác không lọt vào Foxy. Thoại vừa đi vừa
nghe giữ lại cần di chuyển. Khi có thoại, HUD chỉ còn vòng HP và SP.

Trong phần hướng dẫn, nút mà bài học yêu cầu sẽ phóng to, thu nhỏ trong một vòng vàng cho đến
khi người chơi chạm vào nó.

## Màn hình khác

- [touch_ui.gd](../../../ui/shared/touch_ui.gd) là nơi duy nhất trả lời đang dùng kiểu điều
  khiển nào. Màn hình dựng một lần phải nghe `bindings_changed` của GameSettings để cập nhật.
- Chữ riêng cho cảm ứng dùng khóa `<KHÓA>_TOUCH` trong catalog EN/VI. `GameText.text()` tự
  chọn biến thể này, nên chỉ cần thêm khóa khi một câu nhắc đến phím hoặc chuột.
- Nút **Quay lại** thay gợi ý Esc; các gợi ý phím ở menu tạm dừng và lửa trại được ẩn.
- Nút hoặc cử chỉ Back của Android đóng màn đang mở (`ui_cancel`), không thoát game.
- Túi đồ: giữ một món đồ để mở bảng thao tác thay cho chuột phải.
- Bản đồ và trang dịch chuyển: nút **Quay lại** nằm góc dưới bên phải như các màn khác và lùi
  từng lớp. Nút **×** ở góc trên bên phải đóng ngay; mở bản đồ lại sẽ vào đúng trang vừa xem.
  Khi xem phòng có thêm nút **+** và **−** ở góc dưới bên phải hải đồ, trên bảng chú giải.
- Màn nhận Bùa và bản vẽ: chạm bất kỳ đâu thay cho phím Space.
- Thoại của NPC, boss, Pico và phụ đề cutscene mở đầu to hơn bản máy tính 20%. Khung thoại
  vừa đi vừa nghe lùi sang phải để chừa cần di chuyển.
- Shop của Silas, lò rèn Tortuga và Croak: nút mua, bán, chế tạo, số lượng và **Quay lại** to hơn
  bản máy tính.

## Tùy chỉnh nút

**Cài đặt → Điều khiển → Tùy chỉnh** mở
[màn chỉnh nút](../../../ui/settings/touch_layout_editor.gd). Kéo để dời nút; chạm một nút để
chỉnh riêng kích thước (70–150%) và độ rõ (20–100%), chạm chỗ trống để chỉnh tất cả. Chỉ
lưu khi bấm **Lưu**; **Khôi phục mặc định** trả lại bố cục gốc.

Vị trí mặc định nằm trong [mobile_layout.gd](../../../gameplay/player/hud/mobile_layout.gd),
dùng chung cho HUD và màn chỉnh. Phần người chơi đã đổi lưu ở khóa `touch_layout` trong
`user://game_settings.cfg`. Khi đổi vị trí mặc định, ghi vị trí cũ vào `PREVIOUS_CENTERS`: mục đã
lưu mà tâm vẫn nằm đúng vị trí cũ (người chơi chỉ đổi cỡ hoặc độ mờ) sẽ theo vị trí mặc định mới,
không giữ chỗ cũ đè lên nút khác.

## Tích hợp Godot

[MobileController](../../../gameplay/player/hud/mobile_controller.gd) nằm trong scene Foxy.
Mỗi ngón tay giữ một điều khiển đến khi thả hoặc bị hủy. Script phát `InputEventAction` cho
Input Map hiện có, gồm cả cường độ của cần di chuyển; Player, vũ khí, Bùa và menu xử lý theo
luật gameplay. Khi mở menu, đổi scene, ẩn HUD hoặc mất focus, overlay nhả các action đang
giữ. Trong gameplay, giả lập chuột từ cảm ứng bị tắt để chạm màn hình không thành đòn đánh;
menu và thoại bật lại.

[PlayerAttackAim](../../../gameplay/player/player_attack_aim.gd) chuyển độ kéo ngắm thành
điểm trên mặt phẳng gameplay.
