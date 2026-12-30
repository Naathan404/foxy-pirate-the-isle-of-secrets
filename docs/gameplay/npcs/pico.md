# Pico — mở đầu New Game

Thoại hiện hành theo [Narrative Context LOCALIZED](../../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md):
Pico che nỗi sợ cô độc bằng vẻ khoác lác và những lời càu nhàu; Foxy ban đầu vẫn theo
đuổi danh vọng. Câu chữ trong các ví dụ dưới đây mô tả luồng bài học, không phải
bản thoại nguyên văn. Khóa `PICO_*`, các câu đáp `FOXY_*` và bản dịch Anh–Việt nằm trong
`dialog/localization/dialogue_en.tres` / `dialogue_vi.tres`; xem
[localization hội thoại](npc_business_logic.md#localization-hội-thoại-anhviệt).

Pico cũng có một bài học sau lần chết đầu tiên ngoài tutorial: bay tới Foxy ở lửa
trại và giải thích mất 50% vàng, thu hồi túi vàng, cùng nguy cơ mất túi cũ khi chết
tiếp. Bài học dùng cờ save `pico_death_taught`; xem
[chết và thu hồi túi vàng](../economy/death_gold_recovery.md).

New Game từ menu đi tới `res://world/biomes/tutorial/wake_shore.tscn`
(Wreckwake Shore), không đi thẳng tới Castaway Cove. Continue vẫn dùng save
hiện tại. Scene này dùng nền, cầu tàu, cây, đá, thuyền và gỗ cùng bộ Coral Valley,
với ánh sáng bình minh lạnh và biển tối; không có quái hay sát thương rơi vực.

## Bỏ qua nhanh phần mở đầu

Nút Bỏ qua hướng dẫn trong Esc dùng chung cho bờ biển và phần hướng dẫn ở Vịnh/rừng.
Nút hoàn tất phần mở đầu, mở Trụ Thủy Triều, giữ/cấp dao găm, bảo đảm có một thuốc
hồi máu, hồi đầy máu và thể lực, đặt điểm hồi sinh ở lửa trại Vịnh. Nếu đã có dao hoặc
thuốc thì không cấp trùng. Không cấp nguyên liệu dư hay quà các chặng sau. Xem
[quy tắc bỏ qua và lưu tiến trình](../../systems/main_pause_menu.md#menu-tạm-dừng).

## Cốt truyện và tiến trình tâm lý hiện hành

Theo GDD chủ dự án gửi ngày 08/12/2026, §2.2.2 và §9.4: Pico từng là thuyền trưởng,
mất toàn bộ thủy thủ đoàn khi lời nguyền bùng phát và mắc kẹt trong hình dạng vẹt.
Ông giữ ý thức cùng phần lớn ký ức, nhưng nỗi sợ cô độc khiến ông muốn giữ người đồng hành.
Ban đầu ông giúp Foxy vì vui mừng có người bầu bạn, khoe chiến tích và gọi Foxy là thủy thủ.
Ông né tránh, đánh trống lảng hoặc nói dối về những điều đáng sợ trên đảo để Foxy không bỏ đi.

Qua hành trình, Pico thực sự quan tâm tới an toàn, cảm xúc và tương lai của Foxy.
Khi Foxy muốn đưa ông cùng ra khơi, ông cảm thấy có lỗi. **Sau ba Ancient Key**, ông
chủ động thú nhận chuyện che giấu, kể điều mình biết về đảo, các cư dân và thủy thủ đoàn.
Foxy vẫn chọn đồng hành; quan hệ chuyển từ phụ thuộc sang lòng tin. Cuối game Pico
chấp nhận chia tay, mong Foxy tiếp tục phiêu lưu và siêu thoát cùng các linh hồn.
Ông có thể vượt qua chấp niệm trước khi lời nguyền chấm dứt, không chỉ bị động chờ cứu.

Đây là tuyến truyện toàn game. Các cảnh Coral Valley bên dưới đang chạy trong code;
cảnh thú nhận sau ba chìa và hồi kết chưa có trigger trong `PicoCoralEncounter`.
Không thêm lời thú nhận sớm vào tutorial hoặc P05–P10b. Chi tiết GDD trao Swift Tail
để mở Dash khác code: tutorial hiện có Dash sẵn và không trao bùa này.

## Luồng bài học

1. Sau Voyage Loading Screen: mắt vẫn nhắm, Foxy tự thoại bốn câu về cái lạnh,
   ký ức bão/đắm tàu và cát dưới tay. Chữ trắng hiện dần, căn giữa theo cả hai chiều
   màn hình, từng chữ dao động nhẹ trên nền mắt nhắm; không có khung thoại, tên hay
   icon tiếp tục. Bấm chuột trái, Space hoặc Enter để đọc tiếp. Chỉ sau khi
   kết thúc câu cuối mới bắt đầu hai lần hé mắt/chớp mắt, hình mờ rồi rõ.
   Foxy đứng yên, còn 1 HP, không có vàng/vật phẩm/vũ khí/Charm; hiệu ứng low-health
   là hiệu ứng HUD đang có của Player.
2. Pico bay tới, hạ cánh rồi hỏi thăm Foxy. Foxy cảm ơn, tự giới thiệu và hỏi về tàu.
   Pico giới thiệu mình là thuyền trưởng, kể đã kéo Foxy khỏi mép nước giữa đống
   gỗ dạt bờ. Foxy biết tàu đã đắm, nhưng chưa từ bỏ ý định khám phá. Hai người
   bắt đầu làm quen trước khi Pico bảo Foxy thử đứng dậy đi lại.
   Bảng tên đổi đúng Foxy/Pico theo từng câu; chỉ câu Pico mới phát giọng và
   điều khiển animation nói của vẹt. Độc thoại trước khi mở mắt không phát giọng Pico.
   Bấm chuột trái hoặc Space (Enter vẫn dùng được) để tiếp tục từng câu; bấm khi chữ đang chạy
   sẽ hiện hết câu trước.
3. WASD: cần thực sự đi được tổng cộng 6 m trên đất.
4. Shift: cần hoàn thành hai Dash (khung mục tiêu cập nhật `0 / 2` → `1 / 2`
   → `2 / 2` ngay khi Dash kết thúc, trước lời thoại tiếp theo) để nhớ cả nhịp
   stamina. Dash vốn có sẵn, **không có Swift Tail**, không trao Charm hoặc mở
   khóa Dash vĩnh viễn.
5. Pico ném một Healing Potion (bình lớn của game, hồi 8 HP), thêm vào túi sau
   khi hoạt cảnh kết thúc. Giữ R, chọn bình, thả R để gắn vào main slot.
6. F: chỉ tiến tiếp khi dùng đúng bình và thực sự hồi HP.
7. Pico ném Dagger, trao vũ khí chưa Forge, chưa tự trang bị. Người chơi mở
   Inventory bằng Tab: ở bước này túi mở sẵn tab Weapon; chọn Dagger/Equip
   rồi đóng Inventory. Mỗi lần mở lại trong bài trang bị đều vào Weapon.
8. **Tập ngắm đánh / Aim your strikes** — Pico bay tới cạnh bù nhìn `PracticeScarecrow`, hạ cánh rồi
   quay mặt về bù nhìn trong hai bài hướng dẫn chiến đấu. Người chơi
   đi lại gần, đặt con trỏ lên bù nhìn và bấm chuột trái; cần **3 nhát trúng
   thật** (đếm `Hits landed`). Nhát chém hụt được nhận xét ngay: đứng xa hơn
   `DAGGER_REACH_METERS` thì Pico nhắc lại gần, đứng gần thì nhắc đặt con trỏ
   lên mục tiêu. Mỗi nhát trúng có lời cổ vũ ngắn.
9. **Đánh liên hoàn / Chain your attacks** — chuỗi Dagger 3 nhát + 1 finisher. Khung mục tiêu đếm
   `Chain x / 4`, Pico hô "One! / Two! / Three! Now the FINISHER!". Nếu click
   trễ khiến chuỗi quay về nhát đầu, Pico nói "Too slow, the chain started
   over" và bộ đếm về 0. Finisher trúng bù nhìn sẽ làm nó vỡ tung (mảnh vỡ
   DestructibleProp), dừng ~1 giây rồi Pico chốt lại nhịp click.
10. Sau combat, Pico tổng hợp phím rồi hẹn gặp ở Castaway Cove. Ngay khi hết
   thoại, khung góc phải hiện **CASTAWAY COVE**, câu "Head north up the pier.
   Pico will meet you there." và thẻ phím WASD, Shift, chuột trái, giữ R, F, Tab.
   Pico bay tới từng chặng và chờ người chơi đến gần. Hai khúc gỗ trên cầu phía
   bắc có collision, mỗi khúc 3 HP, dùng nguyên hệ thống DestructibleProp và
   mảnh vỡ hiện tại. Script riêng `world/biomes/tutorial/passage_log.gd` chỉ nhận
   sát thương từ người chơi, bỏ qua lệnh `break_from_impact()`; không tự phá gỗ
   khi hoàn thành bài bù nhìn hoặc hội thoại. Gỗ bị khóa (`locked`) tới bước này:
   chém sớm không gây sát thương, Pico nhắc tập với bù nhìn trước
   (`PICO_TUTORIAL_LOGS_LATER`). Người chơi tự khám phá việc phá gỗ:
   không có mục tiêu phá gỗ hay bộ đếm. Phá cả hai thì mở cửa
   và Pico bay tiếp, không ngắt điều khiển bằng một hội thoại nữa. Thẻ tóm tắt
   giữ nguyên suốt đoạn ra cầu.
11. Nghe Pico nói xong vẫn ở bãi tutorial. Người chơi tự đi tiếp về phía bắc;
    vùng chuyển scene nằm ở cuối cầu (khoảng Z=-38), tách khỏi vị trí hai khúc gỗ.
    Chạm vùng này tới cuối **Lối Xác Tàu** của Hub (trigger `wreck_path`). Giữ nguyên
    HP, bình đã uống, Dagger và story flag `pico_intro_completed`. Pico hẹn gặp lại ở
    Cove; tutorial không ghi đè save cũ khi bấm New Game. Phần tiếp theo ở mục
    "Phần 2" bên dưới.

## Phần 2 — Castaway Cove và Castaway Grove

Script `gameplay/npcs/pico/pico_cove_guide.gd` gắn vào node `PicoCoveGuide`
(`castaway_cove.tscn`, `place = COVE`) và `PicoGroveGuide` (`castaway_grove.tscn`,
`place = GROVE`). Tiến độ nằm trong story flag nên giữ qua đổi scene, nghỉ, chết và save;
mỗi scene tự đọc flag để biết mình đang ở bước nào.

Mọi đoạn thoại của hai guide đều khóa di chuyển của Foxy tới hết thoại.

| Bước | Ở đâu | Người chơi làm | Xong khi | Flag |
| --- | --- | --- | --- | --- |
| 09 A safe fire | Cove | Mở cảnh: Foxy xuất hiện ở đầu nam Lối Xác Tàu trong màn đen, tự đi lên phía bắc 8,5 m (55% tốc độ chạy) trong khi màn hình sáng dần 2,6 s, người chơi chưa điều khiển được. Sau đó Pico bay theo, đáp cạnh Foxy, kể về Cove và dạy lửa trại; Pico dẫn đường tới lửa trại theo từng chặng (`campfire_stops`), chỉ bay tiếp khi Foxy tới trong 7 m hoặc đã đi vượt lên; mũi tên `CampfireBeacon` chỉ vào lửa trại tới khi Foxy nghỉ | Bắt đầu nghỉ ở lửa trại (Rest hoặc Rest and Save) | `pico_cove_rested` (đặt trước khi ghi save) |
| 10 The waystone | Cove | Pico dẫn Foxy tới trụ đá dịch chuyển, giải thích rồi ném 20 đồng vàng (xu bay vào sau khi hết thoại); Foxy sửa trụ | Trụ sửa xong (`built.hub_waystone`) | |
| 11 The Tide Pillar | Cove | Sau màn nghỉ, Pico giải thích hồi máu, thế giới hồi lại và hồi sinh ở lửa trại, rồi bay từng chặng dọc đường Đông, chờ Foxy tới gần | Foxy tới gần Pico ở Tide Pillar (6 m): Pico chỉ sang Coral Valley, nói màn sương là một lời nguyền và hẹn kể sau (cảnh `mist_campfire`), rồi đưa công thức 3 Pebble, 5 Fiber, 3 Wood Log | `pico_cove_gate_shown` |
| 12 Gather materials | Grove | Lần đầu vào Grove, Pico bay vào dạy: đá cho Pebble, cỏ cho Fiber, cây to cho Wood Log, đi qua đồ rơi để nhặt. Khung mục tiêu đếm từng loại theo túi đồ; nhặt được thì Pico nhắc còn thiếu bao nhiêu | Túi đủ cả ba loại | `pico_grove_taught` (bài dạy chỉ một lần) |
| 13 Mend the pillar | Cove | Pico chờ cạnh Tide Pillar; tương tác với trụ, bấm Repair | Trụ sửa xong (`built.water_pillar`) | |
| Tour | Cove | Đóng menu sửa, Pico mừng rồi camera lướt qua lò rèn, trụ Lửa, trụ Cỏ, trụ Gió, mỗi nơi một câu; quay lại Foxy, Pico chỉ đường sang Coral Valley, giới thiệu Blubberbeard và chiếc chìa khóa cổ rồi bay đi | Hết thoại | `pico_cove_completed` |

- Trụ đá dịch chuyển: số vàng Pico ném đúng bằng phần còn thiếu so với giá sửa trong
  `data/buildings/hub_waystone.tres`, nên thoát giữa chừng không nhận dư. Đổi giá thì sửa cả
  câu `PICO_WAYSTONE_003`. Bỏ qua hướng dẫn và save đã xong phần Cove được tính là đã sửa.
- `ObjectiveCompass` (`gameplay/npcs/pico/objective_compass.gd`) là mũi tên nhỏ dưới chân Foxy,
  chỉ về mục tiêu hiện tại (`PicoCoveGuide.get_objective_position()`), ẩn khi đang thoại, khi
  đã tới gần và khi gom đồ trong Grove. Xong tour thì chỉ đường sang Coral Valley cho tới lần
  đầu vào đó.
- Bán hoặc mất nguyên liệu thì bước 13 quay lại bước 12; khung mục tiêu luôn đếm theo túi.
- Chết hoặc Continue giữa chừng: Pico đứng sẵn ở chỗ chờ của bước hiện tại, không lặp
  lại bài đã dạy.
- Grove chỉ có Pico ở bước 12–13. Sau `pico_cove_completed` cả hai scene bỏ Pico và guide.
- Danh sách điểm dừng nằm ở `PicoPerches` trong mỗi scene; danh sách công trình và câu thoại
  của đoạn tour là `tour_stops` của `PicoCoveGuide` (các `BuildingSite`); câu thoại nằm trong hằng `TOUR_LINES` của script, tra theo cờ công trình.
- Cuối tour công trình, Pico bay tới lối vào chợ đen ở đường Tây, camera lia theo;
  Pico chỉ rõ đây là đường tới Silas, nơi bán nguyên liệu dư và mua vật tư/Charm bằng
  vàng. Camera trở lại Foxy rồi mới chạy thoại kết thúc tour. Export
  `black_market_entrance` trỏ trực tiếp tới `WestRoad/SilasTentEntrance`, nên điểm
  giới thiệu đi theo vị trí cổng thật; không tự chuyển phòng hoặc bắt mua hàng.
- Công thức trụ đọc thẳng từ `data/buildings/water_pillar.tres`; đổi công thức thì Grove phải
  đổi số tài nguyên tương ứng (xem [Bố cục Hub](../../world/hub_layout.md)).
- Save v3 trở về trước (trước khi Tide Pillar phải sửa) được migration cấp `built.water_pillar`
  và `pico_cove_completed`, nên người chơi cũ không bị khóa khỏi Coral Valley.

### Mũi tên chỉ đường

`PathGuideArrow` (`gameplay/npcs/pico/path_guide_arrow.gd`) vẽ ba chữ V phát sáng nằm
trên đất, sáng lần lượt theo hướng cần đi (trục -Z của node). Hai mũi tên ở
`GuideArrows` trong `castaway_cove.tscn`:

- `GrovePathArrow`: trên lối xuống Castaway Grove, chỉ hiện ở bước 12 (Gather materials).
  `PicoCoveGuide` bật/tắt qua export `grove_arrow`.
- `CoralValleyArrow`: trên đường Đông, hiện khi có cờ `pico_cove_completed` và tắt hẳn
  sau lần đầu vào `coral_valley/map/room_00.tscn` (đọc `map_progress`, nên đúng cả sau
  Continue). Cấu hình bằng `unlock_flag` và `destination_scene`.

Dời hoặc xoay node để đổi vị trí và hướng; màu, nhịp nhấp nháy là hằng số trong script.

### Bài bản đồ sau trận đầu Coral Valley

`gameplay/npcs/pico/pico_valley_guide.gd` gắn ở `PicoValleyGuide` trong
`world/biomes/coral_valley/map/room_01.tscn`. Sau tín hiệu `RaidLockdown.raid_cleared`:

1. Khóa điều khiển và lối ra, cho Foxy tự đi bằng animation di chuyển tới
   `PicoSafeSpot` ở `(0, 0.21, 9)`, giữa phần đất phía nam, ngoài vùng Flat Tide.
   Tạm dừng mô phỏng sóng trong đoạn đi bắt buộc để tránh bị đẩy lệch; tới cát khô thì
   sóng chạy lại bình thường. Nếu đường bị chặn quá 20 giây, trả quyền điều khiển;
   lần vào phòng sau sẽ thử lại, không dịch chuyển tức thời nhân vật.
2. Pico bay tới, đáp bên Foxy và giải thích bản đồ: phím M (icon cùng bộ phím hướng dẫn),
   chọn Coral Valley, xem vị trí/phòng đã khám phá, zoom bằng con lăn và kéo để xem.
   Chờ người chơi thực sự mở rồi đóng bản đồ; trong bước này chỉ cho phép thao tác bản đồ.
3. Pico ném lần lượt **3 Healing Potion và 1 Stamina Potion**. Bình được thêm
   vào túi và hiện thông báo nhặt đồ; phần vượt sức chứa trở thành pickup trên cát cạnh
   Foxy, không tự tăng sức chứa bình.
4. Pico gợi ý một sinh vật lớn đang ẩn mình thống trị Coral Valley, nhắc chuẩn bị tiếp tế
   và quan sát thủy triều, rồi bay đi. Trả lại điều khiển và mở các lối ra.

Story flag `pico_valley_map_taught` ngăn lặp lại đoạn gặp. Hai flag
`pico_valley_health_given` và `pico_valley_stamina_given` ngăn tặng trùng nếu đoạn thoại
chưa hoàn tất. Phòng đã clear nhưng chưa học bản đồ sẽ bắt đầu lại đoạn gặp sau khi
loading kết thúc. Không thay đổi schema save; dùng cơ chế story flag hiện có.

Bù nhìn (`world/biomes/tutorial/practice_scarecrow.tscn`) kế thừa art của
Training Dummy ở Hub: nhận đòn, nháy sáng, tung bụi và hiện số sát thương nhưng
không mất máu, nên người chơi đánh bao nhiêu cũng được. Chỉ tutorial gọi
`break_from_impact()` khi finisher trúng.

Các bài học trước khi hết combat hiện mục tiêu thường trực và lời nhắc sau
20 giây chơi thực. Đoạn tự khám phá khúc gỗ chỉ giữ thẻ Castaway Cove và phím,
không có lời nhắc phá gỗ.
Pico nhắc trong khung mục tiêu, không ép mở lại hội thoại. Pause, Inventory và
Quick Potions không tính thời gian càu nhàu. Lời thoại giải thích thêm stamina,
số bình còn lại và cách lưu ở lửa trại.

Khung mục tiêu (`pico_tutorial_ui.gd`) là tracker gọn ở góc trên phải: rộng 250 px, chữ 17 px,
lề giấy hẹp hơn hộp thoại. Tiêu đề (màu vàng), mô tả và dòng đếm luôn hiện cho tới khi mục tiêu
đổi, không tự thu gọn. Dòng đếm đủ chuyển xanh và có dấu ✓. Khi Foxy đi vào vùng bảng che trên
màn hình, bảng mờ còn 65%.

Ở bước trang bị dao găm, `pico_equip_highlight.gd` vẽ khung nét cọ của menu, mũi chỉ
`assets/ui/tutorial/guide_pointer.png` và ruy băng đỏ chứa câu nhắc ngay trên Inventory, lần lượt chỉ vào thẻ Vũ khí, ô Dao găm, nút Trang bị rồi nút quay lại.

## Cấu trúc và giới hạn

Ảnh phím/chuột và đổi tag `[key=...]` nằm ở `ui/shared/input_icons.gd`.
`pico_tutorial_ui.gd` gọi `with_key_images()` với chiều cao 30 px; theme, giấy thoại,
bảng tên và icon tiếp tục lấy từ `ui/shared/ui_styles.gd`. Các bài hướng dẫn tiếp
tục dùng chung UI này, không cần khai báo lại tài nguyên.

Khung thoại Pico dùng bố cục như Pirate Dialogue của các NPC: giấy 900×196 px,
cách đáy 22 px, bảng tên nhô trên giấy tại `(24, -40)`, tên cỡ 30 với font tiêu đề
chung, nội dung cỡ 26 với font hội thoại. Bảng tên tự thu/phình theo tên Pico/Foxy
và ngôn ngữ. Icon tiếp tục 104×32 px ở góc dưới phải; không chiếm thêm hàng nội dung.
Cửa sổ hẹp hơn sẽ thu chiều rộng khung, giữ lề hai bên. Chữ nổi lúc Foxy tỉnh dậy
và bảng mục tiêu vẫn dùng bố cục riêng. Bản xem `save_load_flow_test.gd -- --pico-ui`
chụp Pico/Foxy ở VI/EN và thoại dài trong cửa sổ nhỏ, không dùng save thật.
Đã xem ảnh 1280×720 và 960×540 ở cả hai locale: tên dài/ngắn và icon phím hiển thị
đủ; qua câu và kết thúc hội thoại hoạt động, lượt preview thoát mã 0, không có lỗi engine.

- `gameplay/npcs/pico/pico_tutorial.gd`: tiến trình, tặng đồ, điều kiện hoàn tất,
  nhắc lại và dẫn đường. Chỉnh khoảng cách/thời gian ở các hằng đầu file.
- `gameplay/ui/dialogue_typing_sound.gd`: tiếng gõ chữ khi lời Pico đang chạy, dùng cùng bộ
  âm và âm lượng với textbox Dialogic của các NPC khác; bỏ qua câu thì ngừng kêu.
- `gameplay/npcs/pico/pico_tutorial_ui.gd`: dùng theme Inventory, paper và
  nameplate của hội thoại hiện tại, cùng icon chuột trái của HUD.
- `gameplay/npcs/pico/pico.tscn`: sprite Pico dùng lại được, có bay và idle.
  Đây là art 2D, không phải Spine.
- `Player.is_action_allowed()`: cổng điều khiển tạm thời của scene tutorial;
  mặc định cho phép mọi hành động ở các scene khác. Inventory, Quick Potions,
  World Map và yêu cầu tấn công/dash tôn trọng cổng này. Pause vẫn hoạt động.
- Chỉ bài học hiện tại và các bài đã học được dùng. Hết tutorial hoặc rời scene
  thì gỡ toàn bộ cổng. Không thay Input Map hay định dạng save.
- Không có checkpoint giữa tutorial. Thoát về menu trước khi nghỉ ở Hub thì
  lần New Game tiếp theo bắt đầu lại; Continue vẫn mở save đã có trước đó.
- Gợi ý theo Ancient Key/Charm và chức năng Pico checkpoint ở các biome là
  phần mở rộng sau; bản này tập trung luồng đầu game được yêu cầu.

## Kiểm tra thủ công

Chọn **New Game**, không chọn Continue. Thử bấm Tab/R/chuột trái ngay khi tỉnh:
chưa mở chức năng chưa được dạy. Thử đứng yên: không được tự qua bài, có lời
nhắc. Thử Esc/pause trong lúc mở mắt và hội thoại. Hoàn tất WASD, hai Dash, giữ R
chọn bình, F, Tab/trang bị. Ở bù nhìn: chém hụt từ xa và từ gần để nghe hai
lời nhắc khác nhau, chém 3 nhát trúng, click trễ một lần để thấy chuỗi bị
reset, rồi đánh trọn combo cho finisher phá bù nhìn; Pico tổng kết toàn bộ phím ngay sau
đó (trước khi bay lên hướng dẫn), rồi mới tới phần phá hai khúc gỗ. Chỉ phá một khúc thì
cửa vẫn khóa. Sang Hub phải chỉ sở hữu Dagger, giữ HP sau hồi và điều khiển bình
thường. Nghỉ/lưu tại lửa trại rồi Continue không chạy lại đoạn mở mắt.

Phần 2: Pico đáp cạnh Foxy ở Lối Xác Tàu. Thử đi qua cổng Coral trước khi sửa (phải bị
chặn). Nghỉ bằng Rest and Save, rồi Continue từ menu: Pico phải chờ ở lửa trại và dẫn
đường Đông. Ở Grove phá hết 20 vật: đúng 3 Pebble, 5 Fiber, 3 Wood Log. Thử bán một
Fiber cho Silas để thấy mục tiêu quay lại bước thu thập. Sửa trụ, xem tour, rồi đi qua
cổng sang Coral Valley.

Mở riêng `wake_shore.tscn` bằng F6 cũng chạy tutorial để chỉnh art/layout;
kiểm tra từ New Game là cần thiết để xác nhận thời điểm sau loading.

## Xác minh khi triển khai

- Harness tạm trong `.godot/` đã chạy toàn luồng qua New Game/loading, kiểm tra
  1 HP và 0 vàng, khóa thao tác, Pause, khoảng cách đi bộ, Dash thực, giữ R mở
  Quick Potions, gán bình qua API, hồi HP, mở Inventory/trang bị, đòn Dagger
  thực sự phá gỗ bằng hitbox, mở cửa và giữ dữ liệu sang Hub: 0 thất bại.
- Bản bù nhìn/combo: harness tạm `.godot/pico_scarecrow_check.gd` (Godot 4.7.2,
  cửa sổ 1280×720) chạy đòn Dagger thật nhắm bằng con trỏ vào bù nhìn: hai Dash,
  nhận xét chém hụt xa, 3 nhát trúng, reset chuỗi khi click trễ, chuỗi 0→3 phá
  bù nhìn, khúc gỗ và mở cửa: 22/22 PASS qua nhiều lượt, save thật không đổi.
  Ảnh không khí đã xem trực tiếp. Chưa thử bằng tay với chuột thật.
- Đã render và xem bố cục hội thoại trong Godot ở 1280×720. Chưa kiểm tra việc
  trỏ chuột chọn bình bằng thao tác tay; harness cửa sổ ẩn dùng API để gán bình.
- `test/save_load_flow_test.gd` đã cập nhật điểm vào New Game là bãi tutorial;
  phần kiểm tra campfire chủ động chuyển tới Hub và dựng phần thưởng Dagger.
  Save/Load/Continue và ba lượt lưu lại: 0 thất bại, mã thoát 0.
- Lint, formatter và `git diff --check` đạt. Các lượt đóng game có cảnh báo
  ObjectDB còn giữ tài nguyên (75–76 instance); chưa xác định nguyên nhân.

## Camera và không khí bờ biển

`wake_shore.tscn` dùng CameraBounds X ±65, Z ±75; cả hai marker nằm trên
mặt đất Y=0. Camera tiếp tục theo Foxy đến khu vực khúc gỗ và đường ra Hub,
tránh việc bị kẹp sớm bởi bounds kế thừa từ base_small_room. FOV 27 giúp
nhân vật rõ hơn. Các thay đổi này chỉ áp dụng cho bãi tutorial.

Ánh sáng dùng tông xanh xám sau bão, giảm cường độ đèn và độ bão hòa.
Mặt đất được hạ màu riêng vì art nền không nhận ánh sáng giống các prop.
`wake_sea.gdshader` dùng các lớp noise biến dạng chậm, tạo mảng nước loang
nhẹ thay cho các dải sóng song song. Điểm phản quang nhỏ neo trong world
sáng rồi mờ dần, được chỉnh bằng `glint_strength`.

Không khí là **sau cơn bão, u ám**: nền và đất tối, lạnh, giảm bão hòa (0.68),
có depth fog xanh xám nhẹ; đèn hướng yếu và lạnh. `storm_gloom.gdshader`
(CanvasLayer -1, dưới HUD) dùng premultiplied alpha để vừa tối vừa thêm sáng:
vignette nặng, bầu trời đè phía trên màn hình và thỉnh thoảng chớp xa loé hai
nhịp ở phía trên. Mưa nằm riêng trong `shore_rain.tscn`: hạt 3D rơi trong một
vùng cố định phủ bãi biển và cầu phía bắc, `local_coords = false`, có depth test.
Camera di chuyển qua mưa thay vì kéo cả lớp mưa theo màn hình. Chỉnh mật độ,
tốc độ, vùng phát tại scene hạt và màu/độ trong ở `shore_rain.gdshader`.
`dawn_rays.gdshader` chỉ giữ một khe sáng rất mờ dưới lớp đó.
Ba instance AmbientFogCloud (tây, đông, mép sóng phía nam) tối và dày hơn,
không bật sương che màn hình.
`DawnAtmosphere/ShoreDarkness` dùng lại shader `arena_darkness.gdshader` của
room_08: bóng đen theo tọa độ thế giới bao quanh bãi, không bám theo camera.
Vùng trong có bán kính X/Z 15/18 m, chuyển tối trong 9 m, tối đa 1,0.
Hành lang phía bắc giữ sáng vừa đủ đến Z=-24 rồi tan dần vào sương đen trong 7 m;
đầu tận cùng cầu được che, còn hai khúc gỗ và bài tập chiến đấu vẫn rõ.
Chỉnh các uniform tại `ShoreDarknessMaterial` trong `wake_shore.tscn`.
`shore_sparks.tscn` tạo các hạt sáng xanh bạc thưa, trôi chậm và tan mềm trên
bãi biển; thay cho hạt bụi vàng mặc định của Foxy trong scene này. Tất cả
hiệu ứng thuộc scene và tự dọn khi sang Hub.

## Icon phím trong hướng dẫn

Hội thoại, bảng mục tiêu và lời nhắc Pico hỗ trợ token `[key=shift]`,
`[key=tab]`, `[key=r]`, `[key=f]`, `[key=w]`, `[key=a]`, `[key=s]`, `[key=d]`,
`[key=enter]`, `[key=space]` và `[key=mouse_left]`. UI chuyển token thành ảnh inline trong
RichTextLabel; không cần viết đường dẫn ảnh trực tiếp trong lời thoại.
Các icon SVG nằm trong `assets/ui/HUD_Fox/Keys/`, dùng màu giấy ngà, nét mực
tối và ký hiệu đỏ; chữ trong SVG được vẽ bằng path để Godot hiển thị ổn định.
Khi thêm lời thoại có token, giữ cách viết hoa/thường như các ví dụ trên.

## Tư thế, nói chuyện và bay của Pico

Pico dùng rig Spine `assets/spine/pico/` (cách dựng lại ở README trong thư mục đó).
`pico_visual.gd` (node `Visual` trong `pico.tscn`) chọn clip và xoay hình theo camera;
`pico.gd` lo bay, đáp, nền và bóng. Gốc rig nằm giữa hai chân nên chân luôn neo tại điểm đậu.
Độ sâu dùng `SpineGroundDepth` như Silas và Tortuga.
Không gắn `pico_skeleton.tres` thẳng vào `pico.tscn` hay `preload` nó: autoload nạp sẵn scene
này, còn lần import đầu của CI chưa có importer Spine. `pico_visual.gd` nạp rig lúc chạy.
Ở Cove, Pico đáp hơi phía trước Foxy (`PLAYER_PERCH_OFFSET`).

| Clip | Khi nào |
| --- | --- |
| `idle` | Đứng yên |
| `fly` | Đang bay hoặc lơ lửng; tiếng đập cánh phát ở mỗi nhịp hạ cánh của clip |
| `land` | Bắt đầu 0,4 giây trước khi chặng bay kết thúc để chân chạm đất đúng lúc |
| `talk`, `talk_bored`, `talk_sad`, `talk_surprised` | Đang nói, theo cảm xúc của câu |

UI phát `speech_changed(active, mood)` theo lúc chữ đang chạy và trong lời nhắc; Pico về `idle`
khi hết câu hoặc người chơi bỏ qua hiệu ứng chữ. Cảm xúc lấy theo khóa thoại trong
`pico_moods.gd`; câu không có trong bảng dùng `talk`. Khi thêm câu buồn, chán hoặc bất ngờ,
thêm khóa của câu vào bảng đó. Pause dừng cả thoại lẫn hoạt ảnh.

Pico dò nền bằng ray trên `CombatLayers.WORLD` khi hạ cánh, loại chính body của
nó khỏi ray. Marker điểm đến chỉ định X/Z, cao độ được lấy từ mặt nền thật.
Chân đặt cao hơn mặt va chạm 0.04 m, có bóng tiếp xúc mềm và collider nhỏ khi
đậu. Collider tắt khi bay. Sprite dùng depth test bình thường để Foxy đi trước
Pico được vẽ đúng thứ tự. `start_airborne` bật ở bãi tutorial: trong lúc chờ
bay vào, Pico vẫn đập cánh/nhấp nhô; không treo tư thế đứng trên không.

`body_height_meters` tính từ chân tới chóp mũ, không kể lông mũ. Không fit lại kích thước
theo từng tư thế.
Trước một đoạn thoại, tutorial chờ Pico hoàn tất chặng bay đang diễn ra.

## Bài học Charm đầu tiên (`room_13`)

Script `gameplay/npcs/pico/pico_charm_guide.gd`, node `PicoCharmGuide` trong `room_13` (thưởng Raid dễ của phòng là Tide Grapple).

1. Chờ Foxy sở hữu Tide Grapple và màn trình diễn mở khóa Charm kết thúc.
2. Khóa cửa và điều khiển; Pico bay tới. Bài chỉ nói về cách dùng Tide Grapple, không dạy mở
   túi hay trang bị.
3. Guide tự gắn Tide Grapple vào socket trống đầu tiên (Q trước), tạm cấp quyền safe location
   trong lúc gắn.
4. Pico giải thích Tide Grapple (phím socket, thường là Q): kéo quái nhỏ, kéo Foxy tới vật lớn,
   đập đồ vật, tốn stamina và hồi chiêu, cọc neo để bay qua vực.
5. Có `practice_post` (`GrapplePost` `PostPractice` trên bãi): Pico bảo Foxy móc thử. Foxy dùng
   lại được mọi thao tác (đánh, lướt, thuốc, túi đồ) và được hồi đủ thể lực cho một lần ném.
   - `practice_post_beacon.gd` đặt mũi tên, nhãn và vòng sáng ở đúng trụ cần móc.
   - Các `GrapplePost` khác trong phòng tắt `accepts_hook`: trụ tối màu, móc bật lại và Pico nhắc
     đúng trụ. Móc xong thì mở lại.
   - Mục tiêu có hai bước: đến gần trụ, rồi giữ phím để ngắm và thả để ném. Nhắc lại sau 12 s.
   - Lối ra bị giữ bằng `room_travel_hold`; chạm vào thì Pico nhắc.
   - Chờ tín hiệu `GrapplePost.hooked`. Pico chỉ giữ Foxy lại để nói khi không còn quái nào nhắm
     vào cô; nếu còn, mục tiêu đổi thành "Thoát khỏi lũ quái". Đầu bài học cũng chờ như vậy.
6. Pico nhắc tới chuỗi đảo tím, bay đi, trả điều khiển và mở cửa.

Cờ `pico_charm_taught` ghi khi xong. Thoát game giữa chừng thì lần sau vào `room_13` học lại;
save đã trang bị Tide Grapple từ trước được ghi cờ luôn, không hiện bài học.

## Các cảnh trò chuyện của Pico

Mở `gameplay/npcs/pico/pico_coral_encounter.tscn` và xem nhóm **Dialogue Keys**.
Mỗi danh sách chứa mã câu từ catalog hội thoại Việt và Anh. Các cảnh được xếp hàng
theo phòng và ghi cờ hoàn tất khi nghe hết.
Mọi cảnh khóa di chuyển của Foxy tới hết thoại. Riêng P09 và P10 có thể giữ chuyển
phòng tới hết thoại qua **Keep Room During P09** và **Keep Room During P10**.
Space hiện hết câu hoặc qua câu.

| Cảnh | Điều kiện |
| --- | --- |
| P05a / P05b | Trong phòng Silas: hết lời chào đầu rồi mới mở quầy; sau lượt ghé đầu tiên, khi đã nhận quà Charm và xong hướng dẫn gắn |
| P05C | Silas kể tin đồn đầu tiên sau khi Pico dặn hỏi lão (`pico_ask_silas_pearls`), ngay trong phòng Silas. `p05c_clue_ask` rồi thẻ "Xem tin đồn"; `pico_voyage_highlight.gd` làm sáng lần lượt tab Hải trình, tin đồn vừa nghe, **Theo dõi**, **Hiện trên bản đồ** (bấm bản đồ trước khi Theo dõi không tính). Đóng bản đồ thì `p05c_after_log`, rồi thẻ "Mở bản đồ": Foxy tự nhấn phím bản đồ rồi đóng. Sau đó `p05c_after_map`: câu `%d` đếm số chỗ có ngọc Silas chưa kể và Foxy chưa đến gần (`RumorTeller.untold(…, true)`), bằng 0 thì bỏ; câu này và câu sau nói từ giờ phải mua tin ở quầy Silas hoặc tự đi tìm. Phòng khóa suốt cảnh, chạm lối ra thì Pico gọi lại (`voyage_nudges` / `map_nudges`). Cờ `pico_p05c_heard` |
| P05D (`p05d_silas_customers`) | Đóng quầy ở một lượt ghé Silas sau P05b mà Pico không có cảnh nào khác: chuyện tàu buôn thưa dần. Cờ `pico_p05d_heard` |
| Màn sương (`mist_campfire`) | Lần đầu nghỉ ở một lửa trại Coral Valley, thường là `room_01`: màn sương, lời nguyền, điều ước. Ở `room_05` cảnh chờ tới khi chuyện bệ Ngọc Triều xong; không phát ở phòng boss. Cờ `pico_coral_mist_heard` |
| Ước mơ (`dream_before_boss`) | Lần đầu bước vào `room_07` khi chưa hạ Blubberbeard. Cờ `pico_coral_dream_heard` |
| P06A | `room_05`, ngay sau khi Foxy đọc chữ khắc trên bệ Ngọc Triều; Pico đã đứng sẵn gần bệ và ở lại cạnh Foxy |
| P06B–F | Nghỉ ở lửa trại `room_05` sau P06A, tự phát: tâm sự về quá khứ (B), màn hình tối rồi sáng lại không chữ, rồi rẽ theo số ngọc trong túi. Đủ ngọc: F rồi tạm biệt. Thiếu ngọc: C (có 1–4) hoặc D (chưa có), rồi E dặn xem Hải trình, chờ Foxy xem, rồi E hỏi Silas và tạm biệt |
| P08a / P08b | Trong ngục `room_33`: hết lời gặp đầu qua song sắt; hết lời cảm ơn sau khi giải cứu |
| P09 | Đặt đủ năm Ngọc Triều và mở cổng ở `room_05` |
| P10 | Rời hang `room_08` bằng chuyển phòng sau khi hạ Blubberbeard |
| P10b | Về Vịnh Lưu Lạc sau khi hạ Blubberbeard, phát một lần |
| Thạch bàn (`seal_opening` + một đoạn kết) | Lần đầu Foxy bấm vào Thạch bàn sau khi xong tour Vịnh (`pico_cove_completed`), kể cả khi lần đầu đó là lúc mang chìa về. Cảnh thay cho câu Foxy tự nói ở lần đó; cờ `pico_seal_heard`. Đoạn kết theo Chìa Thủy Triều: chưa hạ Blubberbeard → `seal_before_boss`; đang mang chìa → `seal_with_key`, thoại xong thì màn đặt chìa chạy tiếp; đã hạ boss nhưng chìa còn trong hang → `seal_key_left`. Chìa đã đặt sẵn (save cũ) thì không phát |
| Sổ quái Coral (`coral_journal_complete`) | Đã mở đủ 8 mục quái Coral trong Nhật ký (Cua, Cua Ẩn Sĩ, Thùng, Xương San Hô và bản tinh anh của từng loại, danh sách cố định `CORAL_JOURNAL_NOTES`). Phát ở lần vào phòng an toàn (`BaseRoom.safe_room`) kế tiếp, kể cả Vịnh. Nếu phòng đó còn cảnh Pico khác chờ, đang có bài học khi gục ngã, hoặc là `room_05` lúc chuyện bệ Ngọc Triều chưa xong, cảnh hoãn sang lần vào phòng an toàn sau; cờ `pico_coral_journal_heard` |

Hai cảnh Màn sương và Ước mơ trước đây nằm trong phần mở đầu. Save bản 9 trở về trước đã nghe ở đó thì
được ghi cờ khi đọc (`MOVED_TALK_FLAGS`). Người bấm bỏ qua hướng dẫn vẫn nghe hai cảnh này.

P10 đổi câu cuối của Foxy thành "quay lại lấy chìa khóa" nếu Foxy rời hang mà chưa nhặt Chìa Thủy Triều.

### Pico bên bệ Ngọc Thủy Triều (P06)

Trạng thái dựng lại từ cờ mỗi lần vào `room_05`, nên sống qua chết, tải save và chuyển phòng:

- Từ khi vào phòng tới hết P06B–E (hoặc tới khi mở cổng), Pico đứng cạnh bệ (`PILLAR_PERCH_OFFSET`).
- Xem bệ xong thì P06A chạy (`pico_p06a_heard`). Xong P06A, Pico ở lại cạnh Foxy, thẻ mục tiêu
  "Nghỉ ở lửa trại" hiện và phòng bị khóa chuyển phòng tới khi Foxy nghỉ. Bệ không hiện lời
  nhắc và không tương tác được trong lúc đó. Foxy đứng yên suốt P06A.
- Nghỉ ở lửa trại `room_05` (cả "Nghỉ" lẫn "Nghỉ và lưu") thì P06B–E phát, rồi Pico bay đi và cờ
  `pico_p06_heard` được ghi. Lúc nghỉ xong, Pico bay tới chỗ ngồi cố định bên phải lửa trại
  (`CAMPFIRE_SEAT_OFFSET`) thay vì đứng cạnh Foxy. Cờ này mở Nhật ký Pico (`data/notes/pico_captain_log.tres`).
  Hết B, màn hình tối rồi sáng lại như lúc nghỉ nhưng không có chữ (`BLACKOUT_*` trong
  `pico_coral_encounter.gd`); C hoặc D rồi E chỉ bắt đầu khi màn hình đã sáng. Nhánh C/D chọn theo
  ngọc trong túi lúc đó. Foxy đứng yên suốt cảnh, kể cả lúc tối.
- Save cũ: đã xem bệ mà chưa nghe P06A thì P06A phát khi vào phòng; cổng đã mở thì Nhật ký được
  cấp im lặng, không có cảnh nào phát.
- Sau màn tối, số ngọc trong túi chọn tuyến (so với `pearls_required` của bệ, mặc định 5):
  - **Đủ ngọc:** `p06f_all_pearls`; không có nhiệm vụ hỏi Silas. Hết thoại, `pico_p06_heard` được ghi để trụ
    nhận ngọc; Pico đứng lại, phòng vẫn khóa và thẻ "Đặt Ngọc Thủy Triều" hiện (chạm lối ra: `pillar_nudges`).
    Cổng mở thì chính Pico đó nói P09 (`_awaiting_gate` chặn cảnh P09 thứ hai), rồi bay đi và phòng mở.
  - **Thiếu ngọc:** `p06c_with_pearls` hoặc `p06d_without_pearls`, rồi `p06e_ask_silas`: Pico dặn đặt ngọc
    vào trụ và bảo đi hỏi Silas. Hết thoại, cờ `pico_ask_silas_pearls` được ghi, Pico bay đi và phòng mở.
    Nếu Silas không còn tin đồn ngọc nào để kể (`RumorTeller.next_untold(…, true)` rỗng), các câu `*_P06E_SILAS_*` bị bỏ
    và cờ không được ghi: không có nhiệm vụ hỏi Silas, không có P05C.
    Thoát game giữa lúc chờ thì lần sau phải nghỉ
    và nghe lại từ P06B.
- Chạm vào lối ra bị khóa lúc chờ nghỉ hoặc chờ đặt ngọc (P06), hoặc lúc chờ Hải trình / bản đồ (P05C): giống Silas ở chợ đen, Foxy dừng lại và Pico
  nói một câu trong khung thoại (`rest_nudges` / `voyage_nudges` / `map_nudges`, lần lượt xoay vòng). Nhấn qua thoại thì Foxy
  tự đi lùi khoảng 3 m về phía Pico (`STEP_BACK_*`), rồi được điều khiển lại và thẻ mục tiêu hiện lại.
- Nhiệm vụ "Hỏi Silas về Ngọc Thủy Triều" (`main_ask_silas`) mở theo cờ `pico_ask_silas_pearls` và
  xong khi Silas kể tin đồn đầu tiên (cờ `rumor_heard_*`), khi đã đủ ngọc, hoặc khi mọi tin đồn đã lộ
  (`AskSilasNothingLeft`; lúc đó Silas không kể gì và P05C không phát). Trong lúc đó
  "Mở Cổng Thủy Triều" (`main_pearls`) chỉ nằm trong Hải trình: thẻ mục tiêu không báo và không theo
  nó (`shown_on_hud` của `StoryQuest`). Hỏi Silas xong, thẻ "Nhiệm vụ mới: Mở Cổng Thủy Triều" mới hiện.
- Cổng mở khi cảnh P06 còn chờ thì các cảnh đó bị bỏ, khóa phòng được gỡ và P09 phát như thường.

## Misty Swamp — Pico dạy về bùn (phòng 29)

Script `gameplay/npcs/pico/pico_misty_plants_guide.gd` gắn vào node `PicoMistyPlantsGuide`
của `room_29.tscn`. Lần đầu vào đầm từ Vịnh, cả cảnh là một mạch:

1. Cái bóng trong sương bảo Foxy quay về rồi trườn đi (`seraphina_mist_warning.gd`).
2. Script đó gọi `play_after_warning()`: Pico bay xuống ngay, Foxy vẫn bị giữ và cửa vẫn khóa. Pico nói
   bóng gió về kẻ trong sương, lảng sang chuyện bùn, rồi chỉ Bông Bật Gió vừa mọc lên.
3. Pico cất cánh, Foxy hỏi với theo. Pico bay khuất thì quái mới trồi lên.

Sau phòng 29, cái bóng còn hiện ba lần không thoại, mỗi lần gần Foxy hơn: phòng 32, 37, 40
(`seraphina_glimpse.gd`, cờ `seraphina_glimpse_XX_seen`). Đã gặp boss thì các lần này không hiện nữa.

Pico không gọi tên Seraphina và không nói đó là ai. Xong lời dặn thì đặt cờ `pico_misty_plants_taught`.
Lời thoại: khóa `PICO_MISTY_MIST_*` / `FOXY_MISTY_MIST_*` trong `dialog/localization/dialogue_{en,vi}.tres`.

Lượt chơi không qua cảnh cái bóng (vào phòng từ phía tây, hoặc rời phòng trước khi Pico tới): Pico bay
xuống khi Foxy tới gần bông hoa, mở đầu bằng hai câu `PICO_MISTY_PLANTS_*` chỉ nói về bùn.

## Misty Swamp — chuyện kể M02–M10

Lời thoại: [kịch bản V4.1](../../lore/FOXY_PIRATE_MISTY_SWAMP_DIALOGUE_2026-12-26.md). Code:
`gameplay/npcs/pico/pico_misty_encounter.gd` (con của `GameManager`); khóa thoại từng cảnh khai trong
`pico_misty_encounter.tscn`.

| Cảnh | Phòng | Phát khi | Cờ đã nghe |
| --- | --- | --- | --- |
| M02 | 35 | Đọc xong bia Đèn Sao | `pico_misty_m02_heard` |
| M03 | 06 | Gặp Bà Croak lần đầu, sau khi bà nhờ việc; bà đã về Vịnh thì không phát | `pico_misty_m03_heard` |
| M04 | 01 | Nghỉ ở lửa trại (tùy chọn) | `pico_misty_m04_heard` |
| M05 | 24 | Nhận mảnh Đèn Sao | `pico_misty_m05_heard` |
| M06 | 35 | Đèn Sao sáng, sau câu của Foxy | `pico_misty_m06_heard` |
| M07 | 37 | Nghỉ ở lửa trại (tùy chọn) | `pico_misty_m07_heard` |
| M08 | 02 | Nghỉ ở lửa trại (tùy chọn); chưa nghe M04 thì dùng `M08_NEW` | `pico_misty_m08_heard` |
| M09 | 03 | Lần đầu vào phòng, Seraphina còn sống | `pico_misty_m09_heard` |
| M10 | 03 | Đã hạ Seraphina và có Chìa Flora; đủ hai chìa thì nối lời mời ra khơi | `pico_misty_m10_heard` |
| Thủy thủ | mọi phòng yên | Đã xem chiếc xuồng ở 11 hoặc đã gặp một thủy thủ (`pico_misty_errands.gd`) | `misty_crew_pico_heard` |
| Xuồng (sau khi gặp thủy thủ trước) | mọi phòng yên | Lần đầu đứng cạnh xuồng ở 11 khi Pico đã nói chuyện thủy thủ | `misty_crew_boat_pico_heard` |
| Đèn đợi khách | mọi phòng yên | Vừa thắp chiếc đèn đầu tiên (`pico_misty_errands.gd`) | `misty_guest_lantern_pico_heard` |
| Quên chìa | 03 | Rời phòng boss khi chưa nhặt Chìa Flora; nói lại mỗi lần | không có |

- Sau M09 Pico ở lại `PicoTalkSpot` của phòng 03 cho tới khi M10 xong.
- Lời mời ra khơi chỉ có một lần trong cả hành trình: cờ `pico_sail_invited`. Vùng khác muốn mời phải
  kiểm tra và đặt chính cờ này.
- Cảnh chỉ bắt đầu khi Foxy rảnh tay 0,4 giây liền: không thoại khác, cửa hàng, thẻ nhật ký hay bài
  học khi gục ngã. Từ lúc Pico bay vào, Foxy đứng yên và cửa phòng giữ tới câu cuối.
- Rời phòng, tải lại hoặc gục giữa chừng thì cảnh **không** được tính là đã nghe. M02, M03, M05, M06 phát
  lại khi trở lại phòng, M04, M07, M08 khi nghỉ lại.
- `PicoTalkSpot` (phòng 01, 02, 24) là chỗ Pico đứng; `subject` là thứ hai người nói tới.
- Khung thoại đọc người nói từ đầu khóa: `FOXY_`, các tên trong `GUEST_NAMES`, còn lại là Pico.

### Pico bay vào, đậu và bay ra

- `find_perch` (`pico_perch_finder.gd`) chọn chỗ đậu ít chồng hình nhất với mọi sprite trên màn hình,
  tránh khung thoại, lửa trại, nước sâu và chỗ có va chạm.
- `arrive_beside` luôn bắt đầu ngoài khung hình, cùng phía với chỗ đậu nên không lướt qua Foxy.
- `depart_from` bay tới khi khuất hẳn khung hình mới xong, kể cả khi camera chạy theo Foxy.

### Thoại trước trận Seraphina

`SeraphinaIntroTalk` trong `room_05`: lần đầu, trận chờ tới hết sáu câu, trong lúc đó hai bên không bị
đánh. Cờ `seraphina_intro_seen` đặt sau câu cuối; các lần sau `BossEncounter` vào trận như thường.
