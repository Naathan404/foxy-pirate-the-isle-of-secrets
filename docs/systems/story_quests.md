# Nhiệm vụ cốt truyện

Mục tiêu chính, nhiệm vụ phụ và lời đồn về Ngọc Triều của một lượt chơi. Hệ này chỉ **nhắc**
người chơi đang theo đuổi gì, không dẫn đường. Nhiệm vụ lặp của Castaway Cove có mục
[Quests](base_building.md#nhiệm-vụ-lặp-tại-castaway-cove) riêng trong Voyage Log.

## Ranh giới giữa nhiệm vụ và tuyến nhân vật

Nguồn cốt truyện là [Narrative Context](../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
đồng bộ GDD gửi ngày 08/12/2026. Foxy bắt đầu vì tò mò và danh vọng, dần muốn giải thoát
các linh hồn. Mốc Pico thú nhận sau **ba Ancient Key** là yêu cầu cốt truyện mới, không
phải quest hoặc trigger đã triển khai. Không lấy số Ngọc Triều làm số Ancient Key:
năm viên ngọc chỉ mở cổng Coral; một chìa cổ đại nhận sau boss vùng này.
Các quest hiện có bên dưới mô tả code. Khi bổ sung ba vùng sau, dùng số chìa cùng sự kiện
riêng để mở hội thoại, giữ thứ tự vùng tự do và không tiết lộ twist trong mục tiêu đầu game.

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

- **HUD** (`quest_hud.gd`, góc trên phải, layer 11): mở 9 s khi có nhiệm vụ mới,
  thêm ngọc, sau rest / chết / tải save (thẻ gồm mô tả và bước kế tiếp); rồi thu còn một dòng tên nhiệm vụ đang theo dõi.
  Ẩn khi
  có thẻ thông báo, khung mục tiêu của Pico, thanh máu boss, hội thoại, menu.
  Hover chuột lên thẻ để mở lại chi tiết mục tiêu đang theo dõi; giữ chi tiết trong lúc hover
  và thu gọn sau 9 s khi rời chuột. Không cần mở tab Voyage và không chặn input chuột chơi game.
- Nhiệm vụ/bước vừa hoàn thành hiện thẻ xanh với dấu hoàn tất trong 3 s trước khi
  chuyển sang mục tiêu tiếp theo. Thẻ mới có nhịp phóng nhẹ và ánh vàng; hoàn thành
  có nhịp sáng xanh. Thay đổi mục tiêu được ghim cũng mở lại thẻ. Header được dịch
  lại khi đổi locale; hover không che thông báo mới hoặc thông báo hoàn thành.
- **Nhiệm vụ bảng** (`board_quest_hud.gd`): thẻ riêng luôn hiện nhiệm vụ đã nhận và
  bộ đếm ở góc trên phải, xếp dưới thẻ mục tiêu/Pico để không đè nhau. Nhận nhiệm vụ,
  tăng tiến độ, hoàn thành và nhận thưởng có hiệu ứng. Đủ chỉ tiêu thì giữ lời nhắc
  về bảng nhận thưởng; chỉ bỏ thẻ sau khi nhận thưởng. Timer thông báo chờ đóng menu,
  hội thoại hoặc banner. Khôi phục save chỉ hiện trạng thái, không giả sự kiện nhận mới.
- `QuestBoardProgress` bổ sung signal `quest_accepted`, `quest_completed`, `quest_claimed`
  (đều kèm `BoardQuest`); `StoryQuestTracker.quest_step_completed` kèm quest và step.
  Đây chỉ là sự kiện UI, không đổi điều kiện nhiệm vụ, thưởng hoặc cấu trúc save.
- Hướng dẫn Pico báo mục tiêu mới và hiển thị dòng xác nhận mục tiêu trước đã xong
  khi chuyển bước; tiến độ số đơn thuần không phát lại thông báo đổi mục tiêu.
- **Tab Voyage** trong Inventory (`voyage_log_tab.gd`): Main, Side, Rumors, Completed; mô tả,
  checklist, thưởng, và với "Forge your first weapon" là nguyên liệu còn thiếu cùng nơi kiếm
  (`quest_materials.gd`, sửa `SOURCES` khi đổi nguồn rơi). Chấm đỏ cho mục chưa xem. **Track**
  ghim lên HUD (không ghim thì theo mục tiêu chính). **Show on map** mở bản đồ và khoanh vòng
  quanh phòng (`WorldMap.show_room`).
- `quest_materials.gd` chỉ tải catalog rèn khi hiển thị nguyên liệu. Không preload catalog
  ở cấp script: recipe tham chiếu scene vũ khí và quay về Player/Inventory, tạo vòng phụ
  thuộc khi import project sạch.
- `QuestCondition.children` dùng `Array[Resource]`, các phần tử vẫn phải là
  `QuestCondition`. Tránh mảng mặc định tự định kiểu `Array[QuestCondition]`: trên
  Godot 4.7.2 nó giữ lại chính script khi thoát editor, gây lỗi resource trong CI.
- Mục ghim và mục chưa xem được lưu cùng `world.story_quests` (`tracked`, `unread`).
- Signal thêm: `quest_progressed` khi bộ đếm tăng.
- Icon ở `assets/ui/quests/quest_icon/` (nạp qua `quest_icons.gd`): tab, loại nhiệm vụ, bước đã /
  chưa làm, cờ đang theo dõi, chấm mới. Ảnh gốc lớn nên import với `size_limit=192` và mipmap;
  thay ảnh mới cùng tên thì giữ hai thiết lập đó. Chìa ngục là `assets/ui/quests/cell_key.png`.

## Bản đồ (`ui/world_map/world_map_quests.gd`)

| Tình trạng đầu mối | Dấu trên bản đồ |
| --- | --- |
| Đang mở, chưa đứng ở đúng phòng | Vòng đứt nét rộng 1,25 ô, tâm lệch khỏi phòng thật 0,6 ô, có chai thư |
| Đang mở, đã đứng ở đúng phòng | Chai thư ghim trên phòng |
| Đã lấy ngọc | Dấu tích ở góc phòng |

- Mục đã ghim đúng phòng vẫn có một vòng nhỏ quanh phòng đó, để nhìn thấy ngay trên bản đồ.
- Mục đang theo dõi (không phải đầu mối) cắm cờ trên `map_room`. Không có mũi tên hay đường đi.
- `exact_room` dành cho ngọc nằm trong phòng ẩn: `rumor_wit` khoanh quanh `23`, chỉ ghim vào
  `24` sau khi đã tới đó.
- **Manh mối của nhiệm vụ phụ** (`QuestStep.clue_room`): vòng và ghim giống đầu mối nhưng màu vàng,
  hiện tới khi bước đó xong. `QuestStep.known` (tùy chọn) giấu cả manh mối lẫn dòng trong tab Voyage
  cho tới khi điều kiện đúng. "Show on map" tới manh mối đầu tiên còn mở.
- Chú giải có thêm "Rumor" và "Objective"; thẻ khi rê chuột vào phòng liệt kê đầu mối / mục tiêu.
- Góc dưới trái (`world_map_objectives.gd`): mục tiêu đang theo dõi, bộ đếm ngọc, các đầu mối mở.

## Nguồn của lời đồn

Khi một lời đồn mở ra, tracker ghi lại Foxy biết nó bằng cách nào; thẻ HUD "NEW RUMOR" và tab
Voyage (dòng "Source:") hiện câu tương ứng. Ghi cùng save ở `world.story_quests.sources`.

| Khóa | Khi nào | Câu hiển thị |
| --- | --- | --- |
| `found` | Đã có ngọc lúc lời đồn mở | Foxy got hold of the pearl before hearing of it. |
| `heard` | Silas kể | Silas told Foxy about it. |
| `remembered` | Mở cùng lúc với `main_pearls` (đã đi qua từ trước) | Foxy remembers passing ... |
| `sighted` | Vào phòng sau khi đã xem bệ ngọc | Foxy picked up this trail at ... |

Phần `...` là `StoryQuest.place` trong `story_quests.tres`. Save cũ, hoặc lời đồn được ghi im
lặng ở lần kiểm tra đầu, không có nguồn và không hiện dòng này. HUD xếp hàng tối đa 8 thẻ để
nhiều lời đồn mở cùng lúc vẫn lần lượt hiện đủ.

## Lời đồn từ NPC

Lời đồn có trong `dialog/npcs/silas/rumors/rumor_<tên>.dtl`, thứ tự: courage, deep, wit, wreckwash,
forge (`RumorTeller.PEARL_NAMES`), rồi bow, shotgun (`BLUEPRINT_NAMES`). `rumor_bow` chỉ tới rương
`room_09` (blueprint Storm Bow), `rumor_shotgun` chỉ tới rương `room_12` (blueprint Thunderpike; giữ ID cũ để không hỏng save). Lời đồn
đã lộ (nghe kể, tự đi gần, đã lấy được) không được kể lại. Chỉ kể khi `main_pearls` đang mở.

- **Lời đồn đầu tiên miễn phí:** khi chưa có cờ `rumor_heard_*` nào, lần đóng quầy kế tiếp (không
  phải lượt ghé đầu) Silas thay lời tạm biệt bằng lời đồn chưa biết đầu tiên trong cả danh sách, rồi
  nói `rumor_price.dtl` (từ giờ phải trả tiền). Hết `rumor_price` mới đặt `rumor_heard_<tên>`.
- **Tin về mảnh Đèn Sao ở Misty:** quầy `09` và `38` có `rumor_topic = STAR_SHARDS`, bán
  `silas_shard_rumor_offer.tres` 75 vàng một tin, không có tin miễn phí. Chỉ bán khi `misty_star` đang mở,
  thứ tự theo `RumorTeller.SHARD_NAMES`; cờ `misty_rumor_heard_<tên>`.
- **Các lời đồn sau phải mua:** quầy Silas có `sells_rumors = true` (`room_07`, `room_19`, `room_35`,
  `room_36` ở Coral Valley; lều Hub thì không) luôn đặt món "Tin đồn" (`data/merchants/silas_rumor_offer.tres`,
  `MerchantOffer.Kind.RUMOR`, 50 vàng) ở ô đầu, ngoài lượt hàng ngẫu nhiên. Chỉ bán lời đồn **ngọc**;
  món ẩn khi chưa nghe lời đồn miễn phí hoặc không còn lời đồn ngọc chưa lộ. Thẻ hiện "Còn X tin"
  (`rumors_left`). Mua thì shop đóng và lời tạm biệt là lời đồn đó; đóng quầy không mua chỉ có lời
  tạm biệt thường.

Code dùng chung cho NPC khác: `rumor_teller.gd` (`next_untold`, `untold`, `for_sale`, `any_heard`).

## Thành phần

| File (`gameplay/quests/story/`) | Vai trò |
| --- | --- |
| `quest_condition.gd` | Resource một điều kiện: cờ, phòng đã vào, boss, Charm, blueprint đang chờ rèn, đã gặp Silas, rương đã mở, nhiệm vụ đã hiện / đã xong, đang mang đủ vật phẩm, `ALL` / `ANY` / `NOT` |
| `quest_step.gd` | Một dòng checklist |
| `story_quest.gd` | Một nhiệm vụ: id, loại, chữ tiếng Anh, thưởng, phòng trên bản đồ, điều kiện, các bước, bộ đếm |
| `story_quest_catalog.gd` | Danh sách nhiệm vụ |
| `story_quest_tracker.gd` | Giữ trạng thái, lưu và phát signal |

Dữ liệu: `data/quests/story/story_quests.tres`, sửa được trong Inspector. `id` là hợp đồng với
save: không đổi sau khi phát hành.

## Danh sách

| id | Hiện khi | Xong khi |
| --- | --- | --- |
| `main_explore` | Vào `00` (hoặc `05`) | Đã xem bệ ngọc ở `05` (`coral_valley_pearl_gate_seen`), hoặc cổng đã mở |
| `main_pearls` (x/5) | Đã xem bệ ngọc ở `05`, hoặc cổng đã mở | Đủ 5 cờ ngọc, hoặc cổng đã mở |
| `main_return` | Xong `main_pearls` | Cổng mở |
| `main_lair` | Cổng mở | Vào `08` |
| `main_captain` | Vào `08` | Hạ Blubberbeard |
| `main_homecoming` | Đã hạ Blubberbeard | Đã đặt Chìa khóa Thủy Triều vào Thạch bàn cổ đại |
| `main_keys` | Đã đặt Chìa khóa Thủy Triều | Đã sửa đủ Trụ Lửa, Trụ Thảo Mộc, Trụ Gió |
| `rumor_courage` / `deep` / `wit` / `wreckwash` / `forge` | Đã hiện `main_pearls` **và** vào `13`·`14` / `13` / `21` / `18` / `11`·`32`, hoặc nghe kể (`rumor_heard_<tên>`), hoặc đã lấy ngọc | Cờ ngọc tương ứng |
| `tortuga_key` | `tortuga_cell_met` | Dọn raid `34` |
| `tortuga_cell` | Đã gặp và có chìa | `tortuga_cell_freed` |
| `tortuga_blueprint` | Đã giải cứu, chưa có blueprint chờ rèn | Có blueprint chờ rèn |
| `tortuga_forge` | Đã giải cứu và có blueprint | `tortuga_first_forge` |
| `tortuga_hub` | Đã rèn món đầu | `tortuga_met_at_hub` |
| `side_posts` | Có Tide Grapple, đã vào `21` | Mở rương đảo của `21` |
| `side_silas` | Vào `04` | Gặp Silas |
| `croak_order` | `croak_order_given` (Bà Croak nhờ kiếm nguyên liệu) | `croak_order_done` |
| `croak_lotus` | `croak_lotus_asked` (Bà Croak nhờ tìm hoa sen sương) | `croak_lotus_sent` |
| `misty_crew` (x/3) | Pico nói xong về chiếc xuồng ở Misty `11` (`misty_crew_pico_heard`) | `misty_crew_launched` |
| `misty_guest_lantern` (x/5) | Pico nói xong về chiếc đèn đầu tiên ở thành phố Misty (`misty_guest_lantern_pico_heard`) | `misty_guest_lantern_home` |
| `side_campfire` | Vào `18` hoặc `26` | Dọn raid `28` |

Save đã có `master_tortuga_recruited` được tính là đã xong `tortuga_key`, `tortuga_cell` và
`tortuga_forge`.

## Cờ do các đợt sau đặt

`tortuga_cell_met`, `tortuga_cell_freed`, `tortuga_first_forge` do chuỗi giải cứu đặt
([chi tiết](../world/coral_valley_expansion.md#tuyển-master-tortuga)). `rumor_heard_<tên>` do Silas đặt
khi kể xong lời đồn. `tortuga_met_at_hub` do Tortuga ở Castaway Cove đặt sau lời chào đầu.

Ngọc Trí Tuệ (`coral_valley_pearl_wit`) nằm ở bệ trong `room_24`, tới từ mỏm đá của `room_23`.
