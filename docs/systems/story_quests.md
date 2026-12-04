# Nhiệm vụ cốt truyện

Mục tiêu chính, nhiệm vụ phụ và lời đồn về Ngọc Triều của một lượt chơi. Hệ này chỉ **nhắc**
người chơi đang theo đuổi gì, không dẫn đường. Dấu đầu mối thường trực trên bản đồ chưa làm.
Khác với bảng nhiệm vụ lặp lại ở hub (`quest_board.gd`).

## Cách hoạt động

Tiến độ được **suy ra từ trạng thái game đã lưu** (cờ cốt truyện, phòng đã vào, boss, rương,
Charm, blueprint, Silas). Mỗi nhiệm vụ có điều kiện `appears` và `completes`. Khi một điều kiện
đúng, `story_quest_tracker.gd` ghi nhiệm vụ là đã hiện hoặc đã xong, nên nhiệm vụ đã hiện không
biến mất và đã xong không mở lại. Bản ghi này được lưu cùng lượt chơi ở `world.story_quests`
(`revealed`, `completed`), tách khỏi `story_flags`; save cũ không có mục này vẫn tải được. New
Game xóa sạch, và `GameManager.save_game` cập nhật bản ghi ngay trước khi ghi file.

- Tracker là node con `StoryQuests` của `GameManager`, kiểm tra mỗi 0,5 s khi đang chơi và đã có
  Player. Gọi `refresh()` nếu cần cập nhật ngay.
- Signal: `quest_revealed`, `quest_completed`, `quests_changed`.
- Lần kiểm tra đầu của một lượt chơi (New Game, hoặc save có từ trước khi có nhiệm vụ) chỉ ghi
  trạng thái, không phát `quest_revealed` / `quest_completed`.
- API cho giao diện: `get_status`, `get_quests(category, status)`, `get_count`, `is_step_done`.

## Giao diện

- **HUD** (`quest_hud.gd`, góc trên phải, layer 11): mở 5 s khi có nhiệm vụ mới, nhiệm vụ xong,
  thêm ngọc, sau rest / chết / tải save; rồi thu còn một dòng tên nhiệm vụ đang theo dõi. Ẩn khi
  có thẻ thông báo, khung mục tiêu của Pico, hội thoại, menu.
- **Tab Voyage** trong Inventory (`voyage_log_tab.gd`): Main, Side, Rumors, Completed; mô tả,
  checklist, thưởng, và với "Forge your first weapon" là nguyên liệu còn thiếu cùng nơi kiếm
  (`quest_materials.gd`, sửa `SOURCES` khi đổi nguồn rơi). Chấm đỏ cho mục chưa xem. **Track**
  ghim lên HUD (không ghim thì theo mục tiêu chính). **Show on map** mở bản đồ và khoanh vòng
  quanh phòng (`WorldMap.show_room`).
- Mục ghim và mục chưa xem được lưu cùng `world.story_quests` (`tracked`, `unread`).
- Signal thêm: `quest_progressed` khi bộ đếm tăng.
- Icon đề xuất ở `assets/ui/quests/proposals/`, **chưa gắn**: tab đang dùng tạm icon Journal,
  checklist và chấm mới đang dùng ký tự.

## Thành phần

| File (`gameplay/quests/story/`) | Vai trò |
| --- | --- |
| `quest_condition.gd` | Resource một điều kiện: cờ, phòng đã vào, boss, Charm, blueprint đang chờ rèn, đã gặp Silas, rương đã mở, nhiệm vụ đã hiện / đã xong, `ALL` / `ANY` / `NOT` |
| `quest_step.gd` | Một dòng checklist |
| `story_quest.gd` | Một nhiệm vụ: id, loại, chữ tiếng Anh, thưởng, phòng trên bản đồ, điều kiện, các bước, bộ đếm |
| `story_quest_catalog.gd` | Danh sách nhiệm vụ |
| `story_quest_tracker.gd` | Giữ trạng thái, lưu và phát signal |

Dữ liệu: `data/quests/story/story_quests.tres`, sửa được trong Inspector. `id` là hợp đồng với
save: không đổi sau khi phát hành.

## Danh sách

| id | Hiện khi | Xong khi |
| --- | --- | --- |
| `main_explore` | Vào `00` (hoặc `05`) | Vào `05` |
| `main_pearls` (x/5) | Vào `05` | Đủ 5 cờ ngọc, hoặc cổng đã mở |
| `main_return` | Xong `main_pearls` | Cổng mở |
| `main_lair` | Cổng mở | Vào `08` |
| `main_captain` | Vào `08` | Hạ Blubberbeard |
| `rumor_courage` / `deep` / `wit` / `wreckwash` / `forge` | Đã hiện `main_pearls` **và** vào `13`·`14` / `13` / `21` / `18` / `11`·`32`, hoặc nghe kể (`rumor_heard_<tên>`), hoặc đã lấy ngọc | Cờ ngọc tương ứng |
| `tortuga_key` | `tortuga_cell_met` | Dọn raid `34` |
| `tortuga_cell` | Đã gặp và có chìa | `tortuga_cell_freed` |
| `tortuga_blueprint` | Đã giải cứu, chưa có blueprint chờ rèn | Có blueprint chờ rèn |
| `tortuga_forge` | Đã giải cứu và có blueprint | `tortuga_first_forge` |
| `tortuga_hub` | Đã rèn món đầu | `tortuga_met_at_hub` |
| `side_posts` | Có Tide Grapple, đã vào `21` | Mở rương đảo của `21` |
| `side_outcrop` | Có Tide Grapple, đã vào `23` | Vào `24` hoặc đã lấy Ngọc Trí Tuệ |
| `side_silas` | Vào `04` | Gặp Silas |
| `side_campfire` | Vào `18` hoặc `26` | Dọn raid `28` |

Save đã có `master_tortuga_recruited` được tính là đã xong `tortuga_key`, `tortuga_cell` và
`tortuga_forge`.

## Cờ do các đợt sau đặt

`tortuga_cell_met`, `tortuga_cell_freed`, `tortuga_first_forge` do chuỗi giải cứu đặt
([chi tiết](../world/coral_valley_expansion.md#tuyển-master-tortuga)). `tortuga_met_at_hub` và
`rumor_heard_<tên>` (lời kể của NPC) chưa có code đặt.

Ngọc Trí Tuệ (`coral_valley_pearl_wit`) nằm ở bệ trong `room_24`, tới từ mỏm đá của `room_23`.
