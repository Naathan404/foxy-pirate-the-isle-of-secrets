# Chọn độ khó cho mỗi file save: quy tắc triển khai

## 0. Trước khi viết code

- Đọc `AGENTS.md` và `docs/project/conventions.md`. Chữ hiển thị phải có cả VI và EN qua
  hệ thống dịch hiện có, tuân theo glossary trong lore LOCALIZED.
- Working tree đang có nhiều thay đổi chưa commit. Giữ nguyên, chỉ sửa phần của tính năng này.
- Không tự thêm tính năng ngoài tài liệu này.

## 1. Phạm vi

Ba mức, độ khó gắn với **từng file save**, không phải cài đặt chung của máy. Độ khó được
**khóa suốt file save**: đó là chiến tích để người chơi khoe, nên không có cách nào đổi giữa chừng.

| ID lưu trong save | VI | EN | Sát thương Foxy nhận | Máu quái và boss |
|---|---|---|---|---|
| `relaxed` | Thư thả | Relaxed | x0.6 | x0.75 |
| `adventure` (mặc định) | Phiêu lưu | Adventure | x1.0 | x1.0 |
| `challenge` | Thử thách | Challenge | x1.4 | x1.3 |

Các hệ số là số khởi điểm để tester tinh chỉnh. Đặt chúng trong Resource dưới `data/`,
không viết cứng trong script.

**Không làm:** đổi số lượng quái, đòn đánh, AI, tốc độ, bố cục phòng, phần thưởng, vàng,
tỉ lệ rơi đồ hoặc giá cả.

## 2. Chọn và hiển thị độ khó

- **New Game:** chọn ô save → màn chọn độ khó → bắt đầu. Con trỏ mặc định ở Phiêu lưu.
  Có nút quay lại, không tạo hay ghi đè save trước khi người chơi xác nhận độ khó.
- Màn chọn phải nói rõ **không đổi được sau khi bắt đầu**.
- Giữ nguyên bước xác nhận ghi đè hiện có.
- **Continue:** dùng độ khó trong save, không hỏi lại.
- **Không** thêm nút đổi độ khó ở lửa trại, menu tạm dừng, cài đặt hay bất cứ đâu.
- **Ô save đã có dữ liệu:** hiện tên độ khó của file đó, nổi bật, nhìn là thấy.
- **Ô save trống:** giữ nguyên giao diện hiện tại, không hiện độ khó. Bấm vào ô trống thì
  mở màn chọn độ khó.
- Ghi đè ô đã có dữ liệu: xác nhận ghi đè như hiện có, rồi mới đến màn chọn độ khó.
- **Menu tạm dừng:** hiện tên độ khó của file đang chơi (chỉ để xem).
- Ba mức phân biệt được bằng tên và biểu tượng hoặc hình dạng, không chỉ bằng màu.

## 3. Save

- Thêm độ khó vào payload trong `gameplay/save/game_save_snapshot.gd`.
- Tăng `VERSION` (đang là 5) và thêm bước `migrate()`: save cũ nhận `adventure`.
- `validate()` từ chối giá trị lạ theo đúng cách đang làm với dữ liệu sai.
- `GameManager.reset_session()` đưa độ khó về mặc định, để save này không lây sang save khác.

## 4. Áp dụng hệ số

- **Một nguồn duy nhất** cho độ khó hiện tại (đặt ở `GameManager` hoặc đối tượng do nó giữ).
- Sát thương Foxy nhận: nhân tại một điểm trong đường nhận sát thương của `Player`.
  Mọi nguồn (quái, boss, đạn, bẫy, độc) phải đi qua điểm đó và chỉ nhân một lần.
  Không nhân vào chi phí máu do chính người chơi chủ động trả (ví dụ hiệu ứng bùa), nếu có.
- Máu quái và boss: nhân khi khởi tạo máu tối đa (`gameplay/enemies/base/enemy_base.gd`,
  `gameplay/bosses/boss_base.gd`). Không sửa file `.tres` dùng chung lúc chạy.
- Quái sinh sau (raid, trứng cua, quái do boss gọi) cũng phải được nhân đúng một lần.
- Ngưỡng chuyển phase của boss theo tỉ lệ phần trăm máu; kiểm tra không còn ngưỡng nào dùng
  số máu tuyệt đối.
- Vật phá được, rương và công trình không đổi máu.

## 5. Chữ hiển thị

Viết tự nhiên ở cả hai ngôn ngữ. Gợi ý:

| Chỗ dùng | VI | EN |
|---|---|---|
| Tiêu đề | Chọn độ khó | Choose your difficulty |
| Thư thả | Foxy chịu ít đòn hơn, kẻ địch dễ hạ hơn. | You take less damage and enemies fall faster. |
| Phiêu lưu | Trải nghiệm cân bằng, đúng như thiết kế. | The balanced, intended experience. |
| Thử thách | Đòn địch đau hơn, kẻ địch trụ lâu hơn. | Enemies hit harder and last longer. |
| Cảnh báo | Chọn rồi sẽ không đổi được trong file save này. | You can't change this later in this save file. |
| Nhãn ở pause và ô save | Độ khó: %s | Difficulty: %s |

Kiểm tra font, xuống dòng, không bị `...` hay tràn ở cả hai locale. Điều khiển được bằng
chuột và bàn phím, giống các menu hiện có.

## 6. Nghiệm thu

- [ ] New Game ở cả ba mức; thoát rồi Continue giữ đúng mức.
- [ ] Ba ô save giữ ba mức khác nhau, không lẫn.
- [ ] Save cũ tải được và hiện Phiêu lưu.
- [ ] Quay lại ở màn chọn độ khó không làm đổi save nào.
- [ ] Ở Phiêu lưu, sát thương và máu y hệt trước khi có tính năng.
- [ ] Ở hai mức còn lại, đo đúng hệ số với quái thường, elite, boss, đạn và quái triệu hồi.
- [ ] Boss chuyển phase đúng ở cả ba mức.
- [ ] Không có cách nào đổi độ khó của file save đang có.
- [ ] Ô save và menu tạm dừng hiện đúng độ khó, đúng cả VI và EN.
- [ ] Các test save trong `test/` không phát sinh lỗi mới. Lưu ý `save_load_edge_test.gd`
      đã fail sẵn 4 mục (xem `docs/plans/loading_performance_handoff.md`).
- [ ] Cập nhật tài liệu hệ thống liên quan trong `docs/`.

Khi báo cáo, ghi rõ phần đã kiểm tra và phần chưa kiểm tra.
