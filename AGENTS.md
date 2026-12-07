# Quy tắc làm việc trong repository

Trước **mỗi công việc viết hoặc sửa code**, bắt buộc đọc
[`docs/project/conventions.md`](docs/project/conventions.md) và tuân theo tài liệu đó.
Chỉ đọc thêm các file liên quan trực tiếp đến yêu cầu; giữ nguyên thay đổi không
liên quan của người dùng. Khi yêu cầu của người dùng hoặc chỉ dẫn hệ thống có xung
đột với tài liệu, ưu tiên yêu cầu và chỉ dẫn có thứ bậc cao hơn.

Mọi thay đổi có chữ hiển thị cho người chơi phải tuân thủ mục **Localization** trong
`docs/project/conventions.md`: bổ sung đồng thời English và Tiếng Việt, dùng hệ
thống dịch hiện có, kiểm tra font, nội dung động và bố cục ở cả hai ngôn ngữ.
Không coi việc thêm một chuỗi tiếng Anh vào UI là hoàn tất công việc.

Nguồn cốt truyện hiện hành duy nhất là
[`FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md`](docs/lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md).
Trước khi viết hoặc sửa nội dung cho người chơi, đọc hồ sơ nhân vật liên quan,
mức tiết lộ ở §11, glossary §13 và tiêu chuẩn hội thoại song ngữ §14.1–14.5.
Các bản Narrative Context trước đó chỉ để tham khảo lịch sử, không dùng để chốt canon.
Viết VI và EN như lời nói tự nhiên của từng nhân vật; không dịch từng chữ giữa hai bản.

## Nội dung cho người chơi: dễ hiểu và tự nhiên là bắt buộc

Áp dụng cho **mọi nội dung**, không chỉ hội thoại: mô tả vật phẩm/bùa/vũ khí,
nhật ký, nhiệm vụ, tên nút, tooltip, menu, HUD, loading và thông báo.

- Người chơi phải hiểu ngay nội dung nói gì, tác dụng là gì hoặc cần làm gì tiếp.
  Dùng câu ngắn, từ quen thuộc và động từ cụ thể; bỏ câu tối nghĩa, sáo rỗng,
  ví von gượng ép, văn hành chính và chi tiết kỹ thuật không giúp người chơi.
- Biên tập VI và EN như hai bản viết tự nhiên độc lập, cùng ý nghĩa và sắc thái.
  **Không dịch word by word, không dùng câu kiểu Google Translate.** Không giữ
  cú pháp tiếng Anh trong câu Việt hoặc dịch ngược máy móc sang tiếng Anh.
- UI chỉ dẫn phải nói rõ thao tác và kết quả. Mô tả cơ chế phải rõ điều kiện,
  hiệu ứng, thời gian và giới hạn khi có; không làm sai số liệu để rút gọn câu.
  Phân biệt chế tạo, cường hóa, hồi chiêu và thời gian kết thúc động tác.
- Dùng tên và thuật ngữ đúng glossary lore LOCALIZED; không trộn tiếng Anh vào
  bản Việt nếu đã có tên Việt. Gọi ngắn khi ngữ cảnh đã rõ, không nhồi danh hiệu.
- Giữ giọng phiêu lưu của game trong mô tả/lore, nhưng ưu tiên dễ hiểu. Không
  tự thêm tiểu sử, quyền năng, lời hứa gameplay hoặc tiết lộ twist để câu hấp dẫn hơn.
- Đọc lại từng nội dung trong ngữ cảnh màn hình thực tế. Soát cả hai locale:
  câu ghép, tham số, tên nút được nhắc tới, xuống dòng, font và chiều rộng nhãn.
  Nội dung khó hiểu, dịch sượng, bị `...`, lệch hoặc tràn UI **chưa được coi là xong**.
