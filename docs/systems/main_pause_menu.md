# Menu chính và menu tạm dừng

## Menu chính

### Ngôn ngữ English / Tiếng Việt

Vào **Settings → General → Language** để đổi ngôn ngữ tức thì. Ngôn ngữ mặc định
là Tiếng Việt; lựa chọn được lưu ở `[general] locale` trong `user://game_settings.cfg`
và áp dụng lại khi khởi động. **Restore defaults** trên tab General trở về Tiếng Việt.

Phạm vi hiện tại: landing page, menu chính, màn hình chọn/xóa/ghi đè save và toàn bộ
Settings (dùng chung với menu tạm dừng), cùng toàn bộ hội thoại hiện có và các mục
tiêu/lời nhắc tutorial Pico. Bản dịch gameplay còn bao gồm loading (kể cả caption
vẽ trên hải đồ), inventory, trang bị, Charm, nhật ký, nhiệm vụ, shop, lò rèn,
lửa trại, công trình, bản đồ và thông báo HUD.
Logo và tên riêng nhân vật được giữ nguyên; tên địa danh có nghĩa được Việt hóa.
Chi tiết bản dịch hội thoại ở
[Business logic NPC](../gameplay/npcs/npc_business_logic.md#localization-hội-thoại-anhviệt).

`ui/localization/menu_translations.gd` chứa các khóa `MENU_*` / `SETTINGS_*` với hai
bản dịch theo thứ tự `en`, `vi`. `GameSettings` đăng ký chúng với `TranslationServer`
trước khi menu được tạo. Chỉnh câu chữ trong bảng này; không đổi ID theo câu dịch.
Text tĩnh trong scene dùng ID, text có tham số dùng `tr(ID)` trước khi định dạng.
Không thay đổi dữ liệu hoặc định dạng save chuyến đi để dịch phần trình bày.

Tiếng Việt dùng Patrick Hand sẵn có cho cả tiêu đề và nút trong phạm vi menu;
font tiêu đề tiếng Anh Shadows Into Light thiếu nhiều dấu tiếng Việt. Theme được
nhân bản một lần và dùng lại. Font/theme nguồn trên đĩa được giữ nguyên.

`ui/localization/game_localization.gd` đăng ký `gameplay_en.tres` / `gameplay_vi.tres`
và chọn font tiếng Việt cho theme gameplay cùng tài nguyên tiêu đề. Khi trở lại
English, font gốc được khôi phục. Các node có font callout riêng dùng lựa chọn
font hỗ trợ tiếng Việt trong `ui_fonts.gd`. Không thêm font hoặc autoload mới.

`game_text.gd` cung cấp `TEXT.text(message)` trả về `String`, dùng được cả trong
formatter static. Catalog gameplay chứa khóa `GAME_TEXT_*` và các alias câu tiếng
Anh cho Label tĩnh, export trong scene và resource cũ. Giữ ID ổn định; khi sửa
câu nguồn, cập nhật cả alias và hai bản dịch. Các bản dịch mới phải tuân theo
mục Localization trong [conventions](../project/conventions.md#localization).

Nội dung UI và mô tả được biên tập độc lập ở cả VI/EN theo lore LOCALIZED, ưu tiên
hiểu ngay thao tác và tác dụng. **Chế tạo** tạo vũ khí mới từ bản thiết kế;
**Cường hóa** thay hiệu ứng/chỉ số của vũ khí đã có. **Lấy đà** là thời gian trước
khi đánh, **Thu đòn** là thời gian kết thúc động tác, khác **Hồi chiêu** của kỹ năng.
**Phá thế** tích lũy theo đòn trúng đến ngưỡng khiến địch khựng lại, khác hiệu ứng
**Choáng**. Tên bùa/vật phẩm theo glossary; các dòng ngắn có thể giữ HP/SP/CP,
còn mô tả đầy đủ dùng máu, thể lực và điểm Hỗn Mang khi dễ hiểu hơn.
Hai nhãn bộ lọc **Tiêu hao**, **Nhiệm vụ** vẫn giữ ngắn; mô tả giải thích tác dụng
không được đổi thông số, thời gian hoặc điều kiện để rút câu. Bản Việt không để
các từ như Chaos, waystone, checkpoint hoặc tên enum lọt vào câu đã dịch.

Nút Back của inventory/shop/forge có chữ tiếng Anh nằm trong ảnh cũ. Bản Việt dùng
`localized_back_button.gd` để vẽ icon phím và chữ thật; bản Anh giữ hình gốc.

Nhãn bộ lọc túi đồ dùng khóa riêng `INVENTORY_FILTER_CONSUMABLE` và
`INVENTORY_FILTER_QUEST`: **Tiêu hao**, **Nhiệm vụ**. Tên loại đầy đủ trong mô tả
vật phẩm vẫn theo glossary. `InventoryFilterChip` đo chữ đã dịch và giảm cỡ font
trong phạm vi cấu hình khi cần; đổi locale cũng cập nhật lại phép đo. Câu túi
trống dùng `INVENTORY_EMPTY_*` theo từng nhóm, không ghép tên enum tiếng Anh.

Tên phụ ngoài glossary lore hiện có bản dịch trong catalog gameplay, gồm
Castaway Grove → **Rừng Lưu Lạc**, Wreckwake Shore → **Bờ Biển Đắm Tàu**,
Crab Kingdom → **Vương Quốc Cua**, Bone Hoard → **Kho Xương** và các phòng
Coral Valley trên bản đồ. Đây là tên hiển thị UI, không bổ sung sự kiện canon.
Banner dùng alias chữ hoa; loading, bản đồ và biển chỉ đường dùng cùng bản dịch.
Biển tách mũi tên khỏi tên địa danh trước khi dịch và dựng lại thẻ khi đổi locale.
Giữ nguyên scene path, ID phòng, quest và save. Khi thêm phòng hoặc địa danh mới,
thêm cả tên thường và alias chữ hoa nếu được dùng trên banner.

`ui/splash/studio_splash.tscn` là `run/main_scene`: logo MEOWGABYTE chạy một lần khi mở game
(phím, chuột hoặc nút tay cầm để bỏ qua) rồi chuyển sang `ui/main_menu/main_menu.tscn`.

### Landing page đầu game

Lần đầu mở menu sau khi khởi động game, `ui/main_menu/landing_page.tscn`
(`MainMenuLanding`) phủ lên menu: dùng chung nền biển (làm tối) và logo, logo phóng 120%
ở giữa màn hình, các nút ẩn và tắt focus. Dưới cùng là dải tối, câu giới thiệu và dòng
**Click any button to continue** nhấp nháy giữa hai ngôi sao.

- Phím, nút chuột (trừ cuộn), nút tay cầm hoặc chạm đều tiếp tục. Di chuột không tính.
  Landing nuốt input; trong 0,6 giây đầu thao tác bị bỏ qua để không lỡ tay skip intro.
- Khi bấm: gợn sóng tại điểm bấm (phím/tay cầm: tại dòng chữ), flash nhẹ, biển sáng lại,
logo trượt về cột trái và các nút trượt vào; nút mặc định nhận focus khi trượt xong. Landing phát `continue_requested` rồi tự giải phóng.
- Chỉ hiện một lần mỗi lần chạy game (biến static); Quit to menu vào thẳng menu.
- Sửa câu chữ bằng khóa `MENU_TAGLINE` / `MENU_PROMPT` trong bảng dịch menu.

### Các nút

Bốn nút:

- **Continue** và **New Game** mở bước chọn file save (`SaveSlotPanel`, ba
  `SaveSlotCard`). Continue bật khi có slot hợp lệ hoặc có
  [bản lưu làm sẵn](save_system.md#bản-lưu-làm-sẵn); `SaveStatus` ghi save mới nhất
  hoặc lý do không tải được. Chọn slot xong, `MainMenu` gọi
  `GameManager.select_save_slot()` rồi `load_saved_game()` hoặc
  `start_new_game(gameplay_scene)`. Xem [Save/Load](save_system.md).
- **Settings** mở cùng trang tùy chọn như menu tạm dừng.
- **Quit** gọi `get_tree().quit()`.

Chuyển bước dùng `MenuSlide`: các nút trượt trái, mờ dần lần lượt; nhóm mới trượt vào
sau đó. Hiệu ứng chỉ đổi offset transform nên không làm container xếp lại. Nút chính đang
ẩn bị tắt focus. Logo thu còn 68% và dời lên. Panel chỉ phát signal (`slot_chosen`,
`erase_confirmed`, `back_requested`); ghi đè và xóa đều phải xác nhận. Điều khiển bị khóa
khi đã bắt đầu vào game. Focus ban đầu ở Continue khi có save hợp lệ, nếu không ở New
Game; phím mũi tên di chuyển, Enter/Space xác nhận, Escape lùi một bước.

`InventoryHoverFeedback` chỉ tween các kênh RGB khi hover/focus. Alpha thuộc hiệu ứng
hiện/ẩn (`InventoryMenuFx.pop`, `MenuSlide`), để di chuột hoặc đổi focus lúc nút đang
hiện không giữ lại độ trong suốt cũ và làm nút bị mờ sau khi chuyển cảnh kết thúc.

Khi menu chính nạp, `GameManager.reset_session()` bỏ ví vàng, trạng thái boss và cờ
debug trong bộ nhớ; không file nào bị xóa hay ghi đè. Trạng thái Player (túi, charm,
vũ khí) chỉ tồn tại trong scene Player và được bỏ cùng scene, trừ khi Continue khôi
phục nó từ save.

### Nhãn giai đoạn phát triển

Góc dưới bên phải có `BuildBadge`: **ALPHA TEST 0.2** (giữ nguyên ở cả hai ngôn ngữ)
và dòng **Work in progress** / **Đang phát triển**.
Nhãn neo theo góc màn hình, dùng font Patrick Hand cùng màu giấy/đỏ sẫm của UI,
không bắt input. Khi chuyển giai đoạn, sửa bản dịch `MENU_ALPHA` trong
`ui/localization/menu_translations.gd`; đây là mốc phát triển, không phải phần trăm hoàn thành.

### Logo và hiệu ứng title

Title là ảnh vẽ tay `assets/spine/main_menu/TitleTextGame_1.png` (logo Fox Pirate) và
`TitleTextGame_2.png` (dòng "The Isle of Secret"), đã nén về bảng 256 màu và thu còn
1000 px / 800 px chiều rộng để giảm dung lượng (từ khoảng 530 KB xuống 62 KB). Hai ảnh là
`TextureRect` trong `TitleBlock`, hoạt ảnh riêng từng phần: logo rơi từ trên xuống rồi nảy
vào chỗ (`logo_drop_pixels`), dòng phụ hiện sau (`tagline_delay_seconds`), mở rộng sang hai bên
và trồi lên; xong cả hai thì trôi nhẹ lên xuống lệch pha nhau. `title_shimmer.gdshader` (với `patina_amount = 0` để giữ
nguyên màu tranh) cho ánh sáng lướt theo chu kỳ trên logo; hiệu ứng không bắt chuột và được
giải phóng cùng menu; không thay đổi luồng save.

### Nền biển nhiều lớp

`Background` dùng `main_menu_backdrop.gd`, ghép 20 lớp PNG từ
`assets/spine/main_menu/` theo rig và thứ tự vẽ gốc. Nút và tiêu đề nằm trong khoảng
trống bên trái. Vignette và hạt sáng được giảm để giữ màu và nét của tranh.

- Intro dài 3 giây: xúc tu trái ngoi trước, thuyền sau 0,2 giây, xúc tu phải sau
  0,4 giây và xúc tu nhỏ sau 0,8 giây. Sóng phía trước che chân các phần đang nổi.
- Chim lần lượt bay từ ngoài cạnh trái tới vị trí, lệch nhau 0,1 giây.
- Cờ đỏ bung từ gốc trái ở 1,5–2,1 giây, đi theo cả vị trí và độ nghiêng của thuyền.
- Sau intro, hòa sang idle 6 giây lặp lại trong 0,45 giây. Thuyền nhấp nhô, sóng
  lắc theo nhịp riêng, xúc tu và cờ có biến dạng mesh từ rig, không chỉ xoay ảnh cứng.
- Parallax chuột được làm mượt, phân 4 độ sâu: trời/chim 0,15; xúc tu 0,4;
  thuyền 0,65; sóng 1. Có overscan và clip để không lộ mép khi di chuột.
- Inspector của Background chỉnh `overscan`, `parallax_pixels`, `parallax_smoothing`,
  `idle_blend_seconds`, `play_intro`. Trong editor xem tư thế idle, không tự chạy intro.

File Spine cung cấp là 3.8.75, không nạp trực tiếp bằng runtime Spine 4.x.
Thư mục nguồn `TitleGame_Spine/` có `.gdignore` để editor không cố import binary 3.8;
PNG ở thư mục cha vẫn được nạp bình thường, file nguồn và video vẫn giữ trên đĩa.
`main_menu_rig.tres` giữ dữ liệu của `TitleGame_parallax.json` cùng tham chiếu texture,
nên tất cả ảnh được đóng gói khi export. Renderer chỉ hỗ trợ các tính năng rig này:
region, weighted mesh, translate/rotate/scale/shear và đường cong Bezier 3.8; không phải
runtime Spine tổng quát. Không sửa dữ liệu Spine nguồn. Khi thay rig hoặc animation,
chạy `python tools/art/bake_main_menu_rig.py` tại gốc repo để cập nhật resource.
Khoảng bay intro của chim được mở rộng trong renderer để bắt đầu ngoài khung.

Nền không xử lý input hay save. Continue/New Game/Quit và điều hướng bàn phím dùng
luồng cũ. Khi rời menu, scene giải phóng các lớp; vào lại menu chạy intro từ đầu.

## Menu tạm dừng

Trong phần mở đầu ở Bờ Biển Đắm Tàu, Vịnh Lưu Lạc hoặc khu rừng thu thập,
menu Esc có nút **Bỏ qua hướng dẫn / Skip Tutorial**. Menu mở được cả khi Pico
đang nói hoặc Foxy đang tỉnh dậy. Bấm một lần để bỏ qua bài học bờ biển,
lửa trại, thu thập và sửa Trụ Thủy Triều; tới Vịnh qua lối `wreck_path` với:

- Dao găm đã sở hữu; chỉ tự trang bị nếu chưa cầm vũ khí, giữ vũ khí và cường hóa đã có.
- Ít nhất 1 thuốc hồi máu; nếu đã có thuốc này thì không cộng thêm. Thuốc được chọn
  sẵn nếu ô thuốc chính đang trống. Túi không đủ chỗ cho thuốc thì từ chối bỏ qua,
  giữ nguyên tiến trình và vật phẩm, để người chơi dọn túi trước.
- Máu và thể lực đầy; lửa trại thật trong Vịnh là điểm hồi sinh.
- Các cờ `pico_intro_completed`, `pico_cove_rested`, `pico_cove_gate_shown`,
  `pico_grove_taught`, `pico_cove_completed`, `built.water_pillar`: đường sang
  Thung Lũng San Hô mở, Pico không chạy lại phần dẫn nhập.

Không cấp dư nguyên liệu sửa trụ, không mở các trụ khác, không cấp trước quà của
Silas hay các bài học sau này. Không tự ghi save hoặc đổi độ khó. Lần nghỉ và lưu
tiếp theo ghi trang bị và story flag bằng định dạng save hiện có, không cần migration.
Nút ẩn khi xong phần mở đầu. `pico_intro_skip.gd` tồn tại dưới GameManager trong lúc
chuyển màn; nếu tải đích thất bại, trả lại cờ, túi đồ và trang bị cũ rồi mở lại bài học.

Kiểm tra ngày 2026-12-08: luồng `save_load_flow_test.gd -- --intro-review` có 0 lỗi
assertion, đi qua nút skip thật ở bờ biển và Vịnh, giữ thuốc/cường hóa, chặn bấm lặp,
lưu/tải lại và xác minh fingerprint save thật không đổi. Đã xem ảnh menu VI/EN ở
1280×720. Nhánh khôi phục khi riêng chuyến skip tải đích lỗi mới được rà code,
chưa ép lỗi I/O trong lượt chạy này. Import toàn project vẫn báo UID audio cũ
`uid://v02r6563vw6l` và lỗi lưu resource đường dẫn rỗng; không coi import là sạch.
Lượt save/load đầu tiên thoát mã 0. Lượt mở rộng `--intro-review` báo 0 assertion lỗi
nhưng kẹt khi thoát engine; đã dừng riêng tiến trình đó sau khi xác minh command line.
Chưa xác định nguyên nhân kẹt ở giai đoạn shutdown, không tính lượt này là pass hoàn toàn.

`ui/pause_menu/pause_menu.tscn` là con của `gameplay/player/foxy.tscn` (cạnh
`InventoryUI`), layer 30. Escape (`ui_cancel`) mở trang trượt từ trái sang phải cùng
vệt mực lan từ mép trái (`ink_reveal.gdshader`, uniform `from_left`; Inventory vẫn
lan từ giữa). Đóng chạy ngược lại: mực thu về trái, trang trượt ra.

- **Resume** hoặc Escape: đóng menu, trả chế độ chuột cũ, `exit_pause_menu()`.
- **Settings** mở trang tùy chọn trong khi game vẫn tạm dừng. Back hoặc Escape
  trở về Pause và đưa focus lại nút Settings.
- **Quit to menu** yêu cầu xác nhận vì tiến độ từ lần lưu gần nhất sẽ mất.
  Sau khi xác nhận, menu gọi `GameManager.return_to_main_menu()`. Nếu transition bị từ chối
  hoặc thất bại, menu vẫn mở và các nút dùng lại được (`state` trở về `PAUSE_MENU`).
- Pause thuộc `GameManager` (`State.PAUSE_MENU`, `enter_pause_menu()`/`exit_pause_menu()`),
  giống Inventory. Không mở khi: chết, `is_gameplay_input_blocked()` (hội thoại,
  potion wheel, Inventory mở), state khác `PLAYING`, hoặc tree đang pause bởi hệ
  thống khác (cinematic nhận Charm/Blueprint, shop, forge, transition).
- Menu xử lý Escape ở `_unhandled_input`, sau shop, forge, Inventory và potion wheel,
  nên một lần nhấn không vừa đóng panel vừa mở pause. Trong lúc đang mở hoặc đóng
  hoặc rời, Escape bị nuốt.
- Menu, tween và input chạy khi pause (`PROCESS_MODE_ALWAYS`, tween bỏ qua time scale).
  `_exit_tree` khôi phục chuột và không tự bỏ pause khi GameManager đang transition.

Khi cửa sổ hoặc ứng dụng mất focus (Alt+Tab, chuyển tab web), PauseMenu đóng
vòng thuốc rồi thử mở menu tạm dừng qua GameManager. Nếu đang chuyển cảnh hoặc
có UI giữ pause, menu không giành quyền điều khiển. Trong lúc cửa sổ còn ở nền,
menu thử lại khi người chơi có thể điều khiển Foxy. Trở lại cửa sổ không tự
tiếp tục trận đấu. Nhấn Tiếp tục hoặc Esc để chơi tiếp.

## Game Settings

Hai menu mở `ui/settings/settings_menu.tscn`. Trang dùng theme Inventory, hiệu ứng
mực lan, nét khắc la bàn và hạt lóe sáng. Tab, các tùy chọn và nút Back hỗ trợ
điều hướng bàn phím. Restore defaults đặt lại tab hiện tại.

- **Chung / General → Độ rung camera / Camera shake** có các mức tắt, 25%, 50%, 75% và
  100% (mặc định). Tùy chọn áp dụng ngay và lưu chung cho mọi chuyến đi.
- **Audio** điều chỉnh trực tiếp năm bus Master, Music, SFX, UI và Ambience. Ambience
  mặc định 40% cho người chơi mới và khi khôi phục cài đặt âm thanh. Mức đã lưu
  tiếp tục được áp dụng khi mở game.
- **Graphics** chỉnh fullscreen, VSync, giới hạn FPS và MSAA 3D. Trên Web,
  chế độ cửa sổ và VSync do trình duyệt quản lý. Trình duyệt dùng Escape để thoát
  toàn màn hình và game không chặn được, nên game tự mở menu tạm dừng khi khung game
  co lại đột ngột. Phím P cũng mở/đóng menu tạm dừng mà vẫn giữ toàn màn hình.
- **Controls** bấm vào binding rồi nhấn phím hoặc nút chuột mới. Mọi thao tác trong
  danh sách đều nhận chuột trái, phải, giữa và hai nút hông; không nhận cuộn chuột.
  Escape hủy khi đang nhận phím. Các phím điều hướng menu được giữ riêng.
  Binding trùng bị từ chối, riêng Space mặc định có thể dùng cho cả Interact và Charm slot 3.
  Mất focus khi đang chờ phím sẽ hủy lần gán đó. Để đổi chỗ hai nút, gán một
  thao tác sang phím trống trước. Chuột phải trên vòng thuốc vẫn chọn bình phụ,
  kể cả sau khi đổi phím. Cú bấm này chặn đúng hành động đang gán cho chuột phải
  đến khi nhả, kể cả khi bấm và nhả trong cùng khung hình.
  Hướng dẫn Pico dùng các tag `[action=...]` để hiển thị binding hiện tại.

Autoload `GameSettings` đọc `user://game_settings.cfg` khi khởi động, áp dụng
AudioServer, thiết lập cửa sổ/viewport và InputMap. Các chỉnh sửa có hiệu lực ngay
và được lưu tự động. Khi kéo slider âm lượng, game lưu lúc thả chuột hoặc rời tab.
Game ghi vào file tạm trước khi thay thế file tùy chọn và giữ thay đổi trong phiên
để có thể thử lưu lại nếu ghi thất bại. Khi khởi động, binding đã lưu bị trùng
trở về mặc định. Tùy chọn dùng chung giữa các slot save và có hiệu lực khi mở thẳng
scene gameplay từ editor.

## Thay đổi contract

- `GameManager.State` thêm `PAUSE_MENU` (cuối enum). Pause và
  [bản đồ thế giới](world_map.md) dùng chung `_enter_menu_state()`/`_exit_menu_state()`. Transition thất bại giờ trả
  `state` về giá trị trước đó thay vì luôn `PLAYING`.
- `GameManager` thêm `main_menu_scene`, `return_to_main_menu()`, `reset_session()`.
- Save/Load: nút Play thay bằng `ContinueButton` + `NewGameButton`, thêm `SaveStatus`;
  `GameManager.State` thêm `REST_MENU` cho menu lửa trại, dùng chung
  `_enter_menu_state()`.
- `ink_reveal.gdshader` thêm `from_left` (mặc định `false`).
- `project.godot`: `run/main_scene` trỏ tới màn logo studio; `boot_splash` là nền đen, không ảnh.

## Nạp sẵn ở menu chính

Khi menu mở, `GameManager.preload_scenes` đọc nền Foxy, phòng đầu của New Game và phòng
của save mới nhất. Bản web một luồng bỏ qua. Cảnh nạp sẵn được nhả sau lần đến phòng đầu tiên.
