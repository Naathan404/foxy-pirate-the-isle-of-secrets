# Độ khó theo bản lưu

New Game đi qua chọn ô lưu, xác nhận ghi đè nếu cần, rồi chọn độ khó. Mặc định là
Phiêu lưu. Chỉ nút Bắt đầu mới áp dụng lựa chọn; Quay lại không sửa phiên hay file.
Độ khó khóa suốt lượt chơi, không nằm trong `GameSettings` và không có UI đổi giữa chừng.
Ô lưu có dữ liệu và menu tạm dừng hiển thị tên cùng một, hai hoặc ba hình thoi.

## Cấu hình cân bằng

Các Resource tại `data/difficulty/` là nơi chỉnh hệ số. `DifficultyCatalog` giữ ID ổn
định; `GameManager` giữ ID của phiên hiện tại. Không sửa Resource trong lúc chơi.

| ID | VI / EN | Sát thương Foxy nhận | Máu quái và boss |
| --- | --- | --- | --- |
| `relaxed` | Thư thả / Relaxed | ×0,6 | ×0,75 |
| `adventure` | Phiêu lưu / Adventure | ×1 | ×1 |
| `challenge` | Thử thách / Challenge | ×1,4 | ×1,2 |

Thử thách tăng áp lực né đòn nhiều hơn sức chịu đòn của địch. Phiêu lưu giữ nguyên
các giá trị gameplay trước tính năng này. Không đổi AI, đòn đánh, tốc độ, số quái,
loot, vàng, giá hay phần thưởng.

Ví dụ từ dữ liệu hiện tại, trước các hiệu ứng tạm thời:

| Đối tượng | Thư thả | Phiêu lưu | Thử thách |
| --- | --- | --- | --- |
| Cua thường (8 HP gốc) | 6 HP | 8 HP | 9,6 HP |
| Cua tinh anh (18 HP gốc) | 13,5 HP | 18 HP | 21,6 HP |
| Blubberbeard (138 HP gốc) | 103,5 HP | 138 HP | 165,6 HP |
| Đòn gây 2 HP trước phòng thủ | 1,2 HP | 2 HP | 2,8 HP |

Đây là mốc số học để kiểm tra cấu hình, không phải số liệu chơi thử thời gian hạ boss.
Cần tiếp tục ghi thời gian giao tranh, đạn/thuốc tiêu hao và số lần chết trong chơi thử
thực tế trước khi chốt cân bằng cuối cùng.

## Điểm áp dụng

- `Player.receive_damage()` nhân sát thương đúng một lần, trước phòng thủ vũ khí/bùa.
  Sát thương trực tiếp, đạn, boss, bẫy và độc cùng đi qua đây. Không sửa DamageContext
  dùng chung, không nhân lại khi xử lý tick độc.
- `Player.finish_void_fall()` giữ nguyên phạt rơi vực, gồm cả trường hợp đến chết.
  Các chi phí tự trừ trực tiếp qua HealthComponent cũng không qua hệ số chiến đấu.
- `EnemyBase._setup_stats()` và `BossBase._ready()` chỉ nhân HP khi HealthComponent
  khởi tạo. Quái đặt sẵn, raid và triệu hồi dùng cùng đường khởi tạo. Không sửa EnemyData
  hoặc BossData dùng chung; vật phá được, rương và công trình giữ máu cũ.
- Phase thật, nút debug chuyển phase và thanh máu boss dùng HP tối đa thực tế.

## Save và kiểm tra

Payload v7 thêm `difficulty` ở gốc. Save v1–v6 được migrate sang `adventure` trong bộ
nhớ. V7 thiếu ID, sai kiểu hoặc ID lạ bị từ chối. Các migration Misty Swamp và thu hồi
vàng của bản 6 được giữ nguyên. Xem [Save/Load](save_system.md).

Continue kiểm tra cấu trúc PackedScene trước, rồi reset/khôi phục world và độ khó
trước khi instantiate scene thật. Không dựng phòng tạm để kiểm tra: các node có thể
lên lịch callback từ `_init`. Nếu thay scene thất bại trước khi thay phòng cũ, bản chụp
phiên và độ khó trước đó được khôi phục. Đọc/chọn slot không áp dụng độ khó của slot.

Các kiểm tra nằm trong bộ test hiện có:

- `test/save_load_flow_test.gd`: ba mức/ba slot, New Game, Continue trước `_ready`, Back,
  lỗi đích tải, badge, hệ số sát thương/độc, HP thường/elite/boss, phase thật và debug.
- `test/save_load_edge_test.gd`: ID thiếu/lạ/sai kiểu, migration v5/v6 không ghi lại file.
- `test/room_state_test.gd`: rơi vực và hồi sinh ở ba mức, migration save v1.
- Chạy `save_load_flow_test.gd` với renderer thật và đối số `-- --difficulty-ui` để
  chụp màn chọn, xác nhận ghi đè, ô save và pause ở VI/EN vào thư mục tạm của hệ điều hành;
  kiểm tra điều hướng bàn phím. Tất cả save trong kiểm tra nằm dưới `user://test_saves/`.

### Kết quả xác minh ngày 08/12/2026

- Lint toàn bộ 650 script của dự án bằng gdtoolkit 4.5.0 đạt.
- Luồng độ khó riêng (`save_load_flow_test.gd -- --difficulty-only`) chạy qua UI New Game
  của cả ba mức, rồi lưu/tải ba slot; kiểm tra hệ số, phase, Back, badge và tải lỗi.
- Kiểm tra UI bằng renderer OpenGL tại 1280×720 đạt, gồm chọn bằng bàn phím. Đã xem
  ảnh VI/EN của màn chọn, danh sách save và pause; nhãn độ khó không mất dấu hay tràn.
- Test trạng thái phòng không có assertion thất bại, gồm rơi vực thường, rơi đến chết
  và giữ độ khó sau hồi sinh ở cả ba mức. Renderer vẫn báo lỗi `blit_rect` với ảnh nén
  ở `scenery_visibility.gd`, nên chưa coi toàn bộ lượt này đạt điều kiện log sạch của CI.
- Test save/load biên vẫn fail đúng bốn mục đã ghi trong
  [loading_performance_handoff.md](../plans/loading_performance_handoff.md). Các mục mới
  về độ khó và migration đạt, không có lỗi engine trong lượt test biên.
- Test Blubberbeard đầy đủ gặp lỗi ở rương thưởng/instantiate pickup và số phần thưởng.
  Đây là phần chưa sửa trong công việc độ khó; kiểm tra HP, phase và HUD trong luồng
  độ khó riêng đạt. Không coi bộ test boss đầy đủ là đã pass.
- Import còn lỗi UID audio bus/empty resource path đã ghi trong tài liệu dự án và cảnh
  báo UID trùng ở Misty Swamp. Không có lỗi parse script mới trong lượt chạy độ khó.
- Các lượt test hoàn tất xác nhận save thật của người chơi không bị thay đổi. Cân bằng
  thực nghiệm về thời gian hạ boss, thuốc/đạn và số lần chết vẫn cần chơi thử thực tế.

## Ki?m tra giao di?n icon (2026-12-08)

- B? icon PNG n?n trong su?t ???c t?o b?ng imagegen, d?a tr?n icon inventory v? boss;
  prompt ??y ?? n?m trong `assets/ui/difficulty/prompts.json`.
- Lint to?n b? script ??t. Lu?ng `--difficulty-only` k?t th?c v?i 0 l?i ki?m tra,
  bao g?m ch?n/l?u/t?i c? ba m?c v? tooltip VI/EN; fingerprint save th?t kh?ng ??i.
- `--difficulty-ui` ch?y b?ng renderer 1280?720: ki?m tra ?nh ch?n m?c, ? save v?
  pause ? VI/EN, icon g?c ph?i, m? t? hai d?ng, b?n ph?m v? Quay l?i.
- Runtime kh?ng b?o `ERROR`/`SCRIPT ERROR`; v?n c? c?nh b?o ObjectDB l?c tho?t.
- Import ?? t?o cache icon, nh?ng l??t editor import c? l?i sao ch?p th? vi?n
  `~libspine_godot.windows.editor.x86_64.dll` v? kh?ng m? ???c GDExtension Spine.
  Ch?a coi l??t import to?n project l? s?ch; kh?ng thay ??i c?u h?nh Spine trong task n?y.
