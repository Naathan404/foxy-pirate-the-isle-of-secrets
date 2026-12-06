# Bật thread cho bản Web (chưa thực hiện)

Đề xuất, chưa áp dụng. Bản Web hiện build không thread, nên nạp "nền" vẫn chặn luồng
chính và `GameManager` bỏ qua việc nạp trước phòng kế bên.

## Được gì

- Màn loading vẫn chuyển động trong lúc đọc resource.
- Nạp trước phòng kế bên tự bật lại: code kiểm tra `OS.has_feature("threads")`.

Không rút ngắn đáng kể thời gian biên dịch shader, vì việc đó vẫn ở luồng chính.

## Rủi ro

- Trang phải chạy ở chế độ cross-origin isolation (SharedArrayBuffer). Một số trình duyệt
  và thiết bị, đáng ngại nhất là Safari/iOS bản cũ, có thể không chạy được.
- Nội dung nhúng từ trang khác có thể bị chặn.
- Chốt chặn `load_stall_seconds` lần đầu có ý nghĩa trên Web, cần theo dõi cảnh báo
  "tải nền ... đứng yên".

## Các bước

1. `tools/web/build_web_template.sh`: đổi `threads=no` thành `threads=yes`. Spine đã có
   `bin/web/libspine_godot.web.template_release.wasm32.wasm` (bản có thread).
2. `export_presets.cfg`, preset `Web`: `variant/thread_support=true`.
3. itch.io → Edit game → Embed options: bật **SharedArrayBuffer support**.
4. Kiểm thử Spine (chớp mắt, dash, chém), chuyển phòng, âm thanh, trên Chrome, Firefox,
   Edge, Safari và một điện thoại.

## Cần quyết định

- Thay hẳn bản không thread, hay phát hành thêm một channel riêng để người dùng trình duyệt
  không hỗ trợ vẫn chơi được (tốn thêm một lượt build và kiểm thử).
