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
| `challenge` | Thử thách | Challenge | x1.4 | x1.2 |

Các hệ số là số khởi điểm để tester tinh chỉnh. Đặt chúng trong Resource dưới `data/`,
không viết cứng trong script.

Thử thách ưu tiên tăng áp lực né đòn, chỉ tăng máu vừa phải để tránh kéo dài giao tranh.
Máu thay đổi cũng làm đổi lượng đạn, thể lực và thuốc người chơi cần dùng, dù giá và loot
giữ nguyên. Khi cân bằng, đo cả thời gian hạ quái/boss và tài nguyên tiêu hao, không chỉ số lần chết.

**Không làm:** đổi số lượng quái, đòn đánh, AI, tốc độ, bố cục phòng, phần thưởng, vàng,
tỉ lệ rơi đồ hoặc giá cả.

## 2. Chọn và hiển thị độ khó

- **New Game:** chọn ô save → màn chọn độ khó → bắt đầu. Con trỏ mặc định ở Phiêu lưu.
  Có nút quay lại, không tạo hay ghi đè save trước khi người chơi xác nhận độ khó.
- Màn chọn phải mô tả ngắn trải nghiệm của từng mức và nói rõ **không đổi được sau khi bắt đầu**.
  Đặt cảnh báo cạnh nút bắt đầu, nhìn thấy trước khi xác nhận; không chỉ để trong tooltip.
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
- Dùng `VERSION = 7` (bản 6 đã gộp hai nhánh save v5) và thêm bước `migrate()`:
  save v1–v6 nhận `adventure`, giữ nguyên migration Misty Swamp và death recovery.
- `validate()` từ chối giá trị lạ theo đúng cách đang làm với dữ liệu sai.
- `GameManager.reset_session()` đưa độ khó về mặc định, để save này không lây sang save khác.
- **New Game:** áp dụng mức đã xác nhận sau khi reset phiên và trước khi tạo scene đầu tiên.
- **Continue/load:** migrate và validate payload trước, rồi áp dụng độ khó **trước khi instantiate
  scene đích / chạy `_ready()`**. Không đợi đến bước khôi phục Player sau khi phòng đã được tạo:
  lúc đó quái đặt sẵn đã khởi tạo máu theo mức cũ.
- Không đổi độ khó của phiên đang chạy chỉ vì người chơi xem/chọn một ô save. Nếu tải thất bại
  và quay lại phiên cũ, khôi phục độ khó cũ cùng trạng thái phiên; payload sai không thay đổi phiên.

## 4. Áp dụng hệ số

- **Một nguồn duy nhất** cho độ khó hiện tại (đặt ở `GameManager` hoặc đối tượng do nó giữ).
- Sát thương Foxy nhận: nhân tại một điểm trong đường nhận sát thương của `Player`.
  Mọi nguồn (quái, boss, đạn, bẫy, độc) phải đi qua điểm đó và chỉ nhân một lần.
  Không nhân vào chi phí máu do chính người chơi chủ động trả (ví dụ hiệu ứng bùa), nếu có.
- **Rơi vực giữ nguyên mức phạt hiện có ở cả ba mức**, gồm cả trường hợp rơi đến chết.
  `Player.finish_void_fall()` đang trừ máu trực tiếp; giữ đường xử lý riêng này, không chuyển
  qua luồng sát thương chiến đấu chỉ để áp dụng độ khó. Quy tắc này không áp dụng cho bẫy
  gây sát thương thông thường: bẫy vẫn chịu hệ số như mục trên.
- Máu quái và boss: nhân khi khởi tạo máu tối đa (`gameplay/enemies/base/enemy_base.gd`,
  `gameplay/bosses/boss_base.gd`). Không sửa file `.tres` dùng chung lúc chạy.
- Quái sinh sau (raid, trứng cua, quái do boss gọi) cũng phải được nhân đúng một lần.
- Ngưỡng chuyển phase của boss theo tỉ lệ phần trăm **máu tối đa thực tế sau khi nhân hệ số**.
  Kiểm tra không còn ngưỡng nào dùng số máu tuyệt đối hoặc lấy máu gốc từ `boss_data.max_hp`.
  Cập nhật cả `BossBase.debug_trigger_phase()`: công cụ hiện tính ngưỡng từ máu gốc, nên có thể
  chuyển sai phase khi thử ở Thư thả/Thử thách. Công cụ debug phải dùng cùng mốc với trận đấu thật.
- Vật phá được, rương và công trình không đổi máu.

## 5. Chữ hiển thị

Viết tự nhiên ở cả hai ngôn ngữ. Gợi ý:

| Chỗ dùng | VI | EN |
|---|---|---|
| Tiêu đề | Chọn độ khó | Choose your difficulty |
| Thư thả | Foxy nhận ít sát thương hơn, kẻ địch dễ hạ hơn. | You take less damage and enemies fall faster. |
| Phiêu lưu | Trải nghiệm cân bằng, đúng như thiết kế. | The balanced, intended experience. |
| Thử thách | Đòn địch đau hơn, kẻ địch trụ lâu hơn. | Enemies hit harder and last longer. |
| Cảnh báo | Chọn rồi sẽ không đổi được trong file save này. | You can't change this later in this save file. |
| Nhãn ở pause và ô save | Độ khó: %s | Difficulty: %s |

Kiểm tra font, xuống dòng, không bị `...` hay tràn ở cả hai locale. Điều khiển được bằng
chuột và bàn phím, giống các menu hiện có.

## 6. Nghiệm thu

- [ ] New Game ở cả ba mức; thoát rồi Continue giữ đúng mức.
- [ ] Ba ô save giữ ba mức khác nhau, không lẫn.
- [ ] Chọn mức mới không bị `reset_session()` ghi lại thành mặc định trước khi tạo phòng.
- [ ] Save cũ tải được và hiện Phiêu lưu.
- [ ] Quay lại ở màn chọn độ khó không làm đổi save nào.
- [ ] Tải lỗi/payload sai không làm đổi độ khó của phiên cũ hoặc nội dung file save.
- [ ] Ở Phiêu lưu, sát thương và máu y hệt trước khi có tính năng.
- [ ] Ở hai mức còn lại, đo đúng hệ số với quái thường, elite, boss, đạn và quái triệu hồi.
- [ ] Sau Continue, quái đặt sẵn và quái sinh sau đều nhận đúng hệ số ngay từ lần xuất hiện đầu.
- [ ] Độc và bẫy nhận hệ số đúng một lần; chi phí máu chủ động và phạt rơi vực không bị nhân.
- [ ] Boss chuyển phase đúng ở cả ba mức, khi chơi thật và khi dùng nút debug chuyển phase.
- [ ] Ghi nhận thời gian hạ boss, số đạn/thuốc tiêu hao và số lần chết ở cả ba mức để cân bằng;
      Thử thách không chỉ kéo dài cùng một trận đánh bằng cách tăng máu.
- [ ] Không có cách nào đổi độ khó của file save đang có.
- [ ] Ô save và menu tạm dừng hiện đúng độ khó, đúng cả VI và EN.
- [ ] Các test save trong `test/` không phát sinh lỗi mới. Lưu ý `save_load_edge_test.gd`
      đã fail sẵn 4 mục (xem `docs/plans/loading_performance_handoff.md`).
- [ ] Cập nhật tài liệu hệ thống liên quan trong `docs/`.

Khi báo cáo, ghi rõ phần đã kiểm tra và phần chưa kiểm tra.
