# Bản mobile: bảo trì, merge và build

Đọc tài liệu này trước khi rebase hoặc merge có đụng tới phần mobile, thêm thao tác mới, thêm màn
hình mới, hoặc viết câu có nhắc tới phím và chuột. Cách chơi, bố cục nút và màn tùy chỉnh nằm ở
[Điều khiển cảm ứng](../gameplay/player/mobile_controller.md).

## Mobile khác bản máy tính ở đâu

Game dùng chung code và scene cho mọi nền tảng. Phần cảm ứng là một lớp phủ cộng với các nhánh rẽ
nhỏ trong màn hình có sẵn:

- [`ui/shared/touch_ui.gd`](../../ui/shared/touch_ui.gd) trả lời đang dùng kiểu điều khiển nào.
  Không tự gọi `OS.has_feature("mobile")` ở chỗ khác.
- [`MobileController`](../../gameplay/player/hud/mobile_controller.gd) phát `InputEventAction`
  vào Input Map có sẵn. Gameplay không có luật riêng cho cảm ứng, trừ hướng ngắm trong
  [`player_attack_aim.gd`](../../gameplay/player/player_attack_aim.gd).
- Chữ riêng cho cảm ứng là khóa `<KHÓA>_TOUCH` trong catalog dịch.

| Hàm trong `touch_ui.gd` | Trả lời câu hỏi |
| --- | --- |
| `enabled()` | Đang hiện điều khiển cảm ứng? Dùng cho hầu hết nhánh rẽ giao diện. |
| `is_native()` | Đang chạy trên điện thoại hoặc máy tính bảng thật? |
| `is_simulated()` | Máy tính đang xem cảm ứng, chuột đóng vai ngón tay? |
| `is_preview()` | Đang xem kiểu điều khiển của thiết bị kia? Khi đó binding bị tắt tiếng. |

## Những điều phải luôn đúng

1. Khi `enabled()` là `false`, phần mobile không đổi cách chơi trên máy tính.
2. Mọi thao tác cần để chơi đều làm được bằng ngón tay. Chỗ còn thiếu ghi ở
   [Giới hạn hiện tại](#giới-hạn-hiện-tại).
3. Trên cảm ứng, không câu nào bảo người chơi nhấn phím hay bấm chuột.
4. Đổi kiểu điều khiển giữa chừng thì màn đang mở cập nhật theo. Màn chỉ dựng một lần phải nghe
   `GameSettings.bindings_changed`.
5. Không đổi tên id trong `DEFAULTS` của `mobile_layout.gd` và không đổi neo của một nút. Bố cục
   người chơi đã lưu dùng đúng id đó, còn `center` là khoảng lệch tính từ neo.

## File chỉ dành cho mobile

Các file này không có bản tương ứng ở máy tính, nên khi xung đột thường giữ bản mobile:

- `gameplay/player/hud/mobile_*.gd`: lớp phủ, nút, cần di chuyển, bố cục, tem tuổi.
- `ui/shared/touch_ui.gd`, `ui/shared/touch_button_size.gd`,
  `ui/shared/localized_back_button.gd` (file cuối còn phục vụ máy tính).
- `ui/settings/touch_layout_editor.gd`.
- `assets/ui/mobile/`, `dialog/ui/dialogue_continue_touch.svg`.

## Móc nối trong file dùng chung

Đây là chỗ dễ mất khi merge. Mất phần nào thì game vẫn chạy, chỉ hỏng âm thầm trên cảm ứng.

| File | Phải còn | Mất thì |
| --- | --- | --- |
| `gameplay/player/foxy.tscn` | Node `MobileController` (`process_mode` Always, `layer` 40) | Không có nút nào. |
| `project.godot` | `config/quit_on_go_back=false`, `window/handheld/orientation=4` | Nút Back của Android thoát game; màn hình xoay dọc. |
| `core/autoload/game_settings.gd` | `touch_layout`, `touch_controls`, tắt tiếng binding khi xem thử, tắt tiếng chuột ở chế độ cảm ứng, chuyển Back thành `ui_cancel` | Mất tùy chỉnh nút; chạm màn hình thành đòn đánh; nút Đánh có thể kẹt. |
| `gameplay/player/player.gd` | `mobile_controls_active`, `mobile_aim_offset_pixels` | Ngắm theo chuột thay vì theo ngón tay. |
| `gameplay/player/player_attack_aim.gd` | `_aim_screen_position` | Đòn đánh lệch hướng. |
| `gameplay/player/hud/player_hud.gd` | `apply_touch_layout`, `apply_desktop_layout`, `set_dialogue_focus` | HUD máy tính chồng lên nút cảm ứng; lúc thoại còn thừa HUD. |
| `ui/localization/game_text.gd` | `text()` đi qua `TOUCH_UI.key` | Mọi câu trở lại bản nhắc phím. |
| `gameplay/ui/dialogue_text_format.gd` | Đổi `[action=…]` thành tên nút | Thoại hiện tên phím. |
| `gameplay/inventory/menu/menu_format.gd` | `action_key` trả tên nút; `key_name` trả tên phím | Menu nhắc phím, hoặc tab gán phím hiện tên nút. |
| `ui/shared/radial_wheel.gd` | `_uses_pointer`, `_update_hover_at` | Vòng chọn thuốc nhảy con trỏ, không chọn được bằng chạm. |
| `gameplay/inventory/potion_quick_select.gd` | `open_for_touch`, `_handle_touch_selection` | Nút đổi thuốc không mở được vòng chọn. |
| `gameplay/inventory/inventory_slot_ui.gd` | `_watch_long_press` | Không mở được bảng thao tác của món đồ. |
| `gameplay/npcs/pico/opening_cutscene.gd` | Nút bỏ qua, nhóm `mobile_cutscene_ui` | Không bỏ qua được; nút điều khiển đè lên cutscene. |
| `gameplay/npcs/pico/pico_tutorial_ui.gd` | Nhóm `mobile_dialogue_ui`, chữ `_TOUCH`, bảng mục tiêu rộng hơn | Thoại hướng dẫn nhắc phím, chạm không qua câu. |
| `ui/shared/ui_styles.gd`, `dialog/ui/pirate_dialogue_style_touch.tres` | `dialogue_scale`, `use_dialogue_style` | Thoại nhỏ trên điện thoại. |
| `npc_base.gd`, `stone_table.gd`, `boss_cutscene_stage.gd`, `dialogue_layout_warmup.gd` | Gọi `use_dialogue_style` trước khi mở timeline | Cuộc thoại đó giữ cỡ của máy tính. |
| `gameplay/quests/story/quest_hud.gd`, `board_quest_hud.gd` | Bề rộng cảm ứng, ẩn gợi ý phím, nhóm `touch_tap_card`, `_fits` | Bảng nhiệm vụ bị nút đè; chạm bảng không mở Hải trình. |
| `gameplay/inventory/inventory_ui.gd` | `open_voyage_log` | Chạm bảng mục tiêu không mở được trang Hải trình. |
| `gameplay/charms/base/charm_effect.gd` và Bùa định hướng | `is_aimed()` | Bùa không mở vòng kéo. |
| Ba bảng shop, `trade_quantity_presets.gd`, `silas_parcel_reveal.gd`, `tortuga_forge_popup.gd` | `TOUCH_SIZE.attach` | Nút shop nhỏ lại trên điện thoại. |
| `gameplay/merchant/silas_shop_panel.tscn` | Script `silas_trade_footer.gd` trên `TradeFooter` | Khung mua bán đè nút Quay lại. |
| `ui/settings/settings_menu.gd` | `_add_controls`, `_add_touch_layout` | Không đổi được kiểu điều khiển. |
| `ui/world_map/` | Nút `TouchBack` (góc dưới phải), nút đóng (góc trên phải), nút + và − trong hải đồ, gợi ý `MAP_HINT_TOUCH_*` chừa chỗ cho nút | Không đóng hoặc phóng được bản đồ. |
| `world/gimmick/misty_mechanisms/misty_rest_bench.gd` | Chạm để đứng dậy | Kẹt trên ghế. |

Danh sách đầy đủ những file đang dùng `touch_ui.gd`:

```powershell
git grep -l "TOUCH_UI\." -- "*.gd"
```

## Tên mà lớp phủ dựa vào

Đổi các tên dưới đây ở phía gameplay thì phải sửa cả `MobileController`. Godot không báo lỗi.

| Tên | Nơi đặt | Lớp phủ dùng để |
| --- | --- | --- |
| Nhóm `player_hud_hidden` | `player_hud.gd` | Ẩn mọi nút. |
| Nhóm `mobile_cutscene_ui` | `opening_cutscene.gd` | Ẩn mọi nút. |
| Nhóm `mobile_dialogue_ui` và biến `talking` | `pico_tutorial_ui.gd` | Biết đang có thoại. |
| Nhóm `touch_dialogue_focus` | `mobile_controller.gd` | HUD nhiệm vụ và thanh máu boss ẩn lúc thoại. HUD mới phải nghe nhóm này. |
| Nhóm `boss_health_shown` | `boss_health_ui.gd` | Ẩn tem tuổi. |
| Dòng mục tiêu của Pico | `dialogue_*.tres`, các script `pico_*guide.gd` | Bảng `LESSONS` trong `mobile_highlight.gd` chọn nút cần làm nổi. |
| `NpcInteractionArea.CURSOR_GROUP`, `is_cursor_interaction_available()`, `prompt_text` | `npc_interaction_area.gd` | Hiện nút Tương tác và chữ trên nút. |
| Nhóm `dialogic_choice_button`, `dialogic_next_indicator` | Dialogic | Không qua câu khi đang chọn; đổi biểu tượng tiếp tục. |
| `is_gameplay_input_blocked()`, `is_action_allowed()`, `dialogue_restricted`, `tutorial_active` | `player.gd` | Ẩn hoặc hiện từng nút. |

Thêm bài hướng dẫn mới có yêu cầu bấm nút thì thêm khóa dòng mục tiêu vào `LESSONS`, hoặc gán
`highlighted_action` trên UI của Pico sau `set_objective`.

`player_hud.gd` còn ẩn các node theo đường dẫn trong `TOUCH_HIDDEN_GAUGE` và
`TOUCH_HIDDEN_SOCKETS`. Đổi tên node trong `player_hud.tscn` thì sửa hai danh sách này.

## Khi thêm tính năng mới

**Thao tác mới trong Input Map**

1. Thêm action vào `GameSettings.ACTIONS`, nếu không xem thử sẽ không tắt tiếng được nó.
2. Thêm tên nút vào `ACTION_LABELS` của `touch_ui.gd` để thoại và menu gọi đúng tên.
3. Thêm nút: id, `DEFAULTS`, `NAMES`, `create()` trong `mobile_layout.gd`; rồi hiện nút trong
   `_sync_controls` của `mobile_controller.gd`. Nút giữ rồi kéo để ngắm thì thêm vào
   `AIMED_CONTROLS`.

**Câu chữ có nhắc phím, chuột, lăn, kéo thả**

- Thêm khóa `<KHÓA>_TOUCH` cho cả EN và VI. Chỉ được bỏ khóa EN khi câu tiếng Anh vốn đã đúng
  cho cảm ứng. Không bao giờ chỉ thêm khóa EN: bản Việt sẽ hiện câu tiếng Anh.
- Code gọi `text()` của `game_text.gd` tự nhận bản cảm ứng. Code gọi `tr()` phải viết
  `tr(TOUCH_UI.key(KHOA))`.

**Màn hình mới**

| Màn máy tính có | Bản cảm ứng cần |
| --- | --- |
| Chờ một phím để tiếp tục | `TOUCH_UI.confirm_event()` hoặc `is_tap()`, nhãn `confirm_label()`. |
| Đóng bằng Esc | Nút gắn `localized_back_button.gd`, hoặc nút Quay lại hiện khi `enabled()`. |
| Chuột phải | Giữ lâu. |
| Lăn chuột | Nút bấm hoặc vuốt. |
| Phím tắt không có nút trên màn | Một nút bấm được. |
| Gợi ý phím cố định trong scene | Ẩn khi `enabled()`, như `_refresh_key_hint` của menu tạm dừng. |
| Vòng chọn theo con trỏ | Kế thừa `RadialWheel` và trả `false` ở `_uses_pointer()` khi mở bằng chạm. |

**Bùa mới có hướng hoặc điểm ngắm:** trả `true` ở `is_aimed()` để nút mở vòng kéo.

**Chỗ mới mở timeline Dialogic:** gọi `UI_STYLES.use_dialogue_style(styles)`, không gọi
`change_style` trực tiếp. Sửa cỡ khung hoặc chữ trong `pirate_dialogue_style.tres` thì sửa theo
tỉ lệ 1,2 trong `pirate_dialogue_style_touch.tres`.

**Nút mới trong shop:** gọi `TOUCH_SIZE.attach(button)`
([`touch_button_size.gd`](../../ui/shared/touch_button_size.gd)).

**Cutscene hoặc cảnh che HUD:** dùng `player_hud_hidden`, hoặc làm cho
`is_gameplay_input_blocked()` trả `true`.

**HUD mới:** bật cảm ứng và xem nó có đè lên nút không, nhất là góc phải dưới, góc trái dưới và
giữa mép trái.

## Rebase hoặc merge `dev`

Rebase viết lại lịch sử, nên báo người đang dùng chung nhánh trước. Lấy hết commit mới trên
remote của nhánh mobile rồi mới rebase, nếu không lần push ép sẽ ghi đè chúng.

```powershell
git fetch origin
git merge --ff-only origin/origin/feat/mobile-controller
# Tên này đã có thì thêm ngày vào sau.
git branch backup/mobile-before-rebase
git rebase origin/dev
```

Nếu merge thay vì rebase, dùng cùng bảng gỡ xung đột và các bước kiểm tra, thay bước 1 bằng việc
đọc `git diff origin/dev HEAD`, rồi push bình thường.

Cách gỡ xung đột thường gặp:

| File | Cách làm |
| --- | --- |
| `*.tres` trong `localization/` | Giữ cả hai khối khóa, sau đó kiểm tra khóa trùng. |
| `radial_wheel.gd`, `potion_quick_select.gd` | Lấy bản `dev`, gắn lại phần cảm ứng theo bảng móc nối. |
| `opening_cutscene.gd`, `pico_tutorial_ui.gd` | Giữ luồng mới của `dev`, đặt lại `add_to_group` vào đúng lúc màn thật sự hiện. |
| `export_presets.cfg` | Giữ preset `Android`, `exclude_filter` của nó phải trùng ba preset còn lại. |
| `project.godot` | Giữ hai thiết lập trong bảng móc nối. Không đưa thay đổi editor tự ghi vào commit. |

Sau khi gỡ xong:

1. So từng commit trước và sau rebase. Dòng nào của mobile biến mất phải giải thích được:

   ```powershell
   git range-diff origin/dev backup/mobile-before-rebase HEAD
   ```

2. Kiểm tra catalog không trùng khóa và không có khóa `_TOUCH` chỉ ở EN. Chạy bằng `python` tại
   thư mục gốc:

   ```python
   import re

   for name in ["ui/localization/gameplay", "dialog/localization/dialogue"]:
       keys = {}
       for lang in ["en", "vi"]:
           with open(f"{name}_{lang}.tres", encoding="utf-8") as catalog:
               found = re.findall(r'^\[&"[^"]*", &"([^"]+)"\]', catalog.read(), re.M)
           keys[lang] = set(found)
           print(name, lang, "duplicates:", len(found) - len(keys[lang]))
       print("EN-only touch keys:", [k for k in keys["en"] - keys["vi"] if k.endswith("_TOUCH")])
   ```

3. Đọc những gì `dev` mới thêm về phím và chuột, rồi áp dụng
   [Khi thêm tính năng mới](#khi-thêm-tính-năng-mới). Xung đột Git không báo được loại thiếu sót này.
4. Chạy lint và import theo [Kiểm thử](../project/testing.md). Script sát trần 1.000 dòng có thể
   vượt sau khi gộp hai phía, như `charm_unlock_presentation.gd`.
5. Chạy danh sách thử bên dưới.
6. Push bằng `--force-with-lease`. Nhánh mobile hiện tại tên đúng là
   `origin/feat/mobile-controller`, cả ở máy lẫn trên remote:

   ```powershell
   git push --force-with-lease origin HEAD:origin/feat/mobile-controller
   ```

## Thử trước khi giao

Trên máy tính, vào **Cài đặt → Điều khiển → Kiểu điều khiển → Điện thoại**, hoặc mở game với
`-- --mobile-controls`. Chuột chỉ đóng vai một ngón, nên thao tác hai ngón phải thử trên thiết bị.

- [ ] Bỏ qua cutscene mở đầu; chạm để qua thoại hướng dẫn.
- [ ] Cần di chuyển nhảy đến chỗ chạm, đi được, nhả tay thì về chỗ cũ.
- [ ] Đánh, kỹ năng vũ khí, Bùa, Lướt, Thuốc; giữ rồi kéo để ngắm.
- [ ] Với **từng vũ khí**, nút Đánh và nút kỹ năng ra đòn thật, không chỉ sáng lên.
- [ ] Giữ ngón tay trên màn hình lúc thoại hoặc menu đóng lại, rồi nhả: nút Đánh vẫn ăn.
- [ ] Bùa định hướng: giữ, kéo theo bốn hướng, nhả mới tung.
- [ ] Bảng nhiệm vụ không đè lên nút, kể cả nhiệm vụ có câu dài nhất ở Tiếng Việt.
- [ ] Thoại NPC, boss, Pico và cutscene to hơn; đổi về Máy tính thì cỡ cũ trở lại từ cuộc
  thoại sau.
- [ ] Ba shop: nút bấm được bằng ngón tay, không đè lên **Quay lại**.
- [ ] Đổi thuốc: chạm và giữ.
- [ ] Nút Tương tác chỉ hiện khi có thứ trong tầm; thử ở lửa trại và NPC.
- [ ] Túi đồ, Bản đồ, Tạm dừng mở và đóng được chỉ bằng nút trên màn hình.
- [ ] Gắn và tháo Bùa bằng chạm và kéo.
- [ ] Đổi nút trong màn tùy chỉnh, lưu, khôi phục.
- [ ] Đổi qua lại Máy tính và Điện thoại khi đang chơi.
- [ ] Đọc gợi ý ở cả English và Tiếng Việt: không còn tên phím, không tràn chữ.
- [ ] Chỉ trên thiết bị: vừa đi vừa đánh, nút Back của Android, tai thỏ và góc bo.

## Build APK

Cần export template của Godot 4.7.2 và Android SDK đã khai trong Editor Settings. Xuất ra ngoài
thư mục repo:

```powershell
godot --headless --path . --export-debug "Android" "../foxy-pirate-builds/foxy-pirate-mobile-debug.apk"
```

Preset `Android` build `arm64-v8a` cho điện thoại và `x86_64` cho giả lập như LDPlayer. Bản
`--export-debug` ký bằng khóa debug, chỉ dùng để thử.

Preset `Android` dùng chung `exclude_filter` với các preset máy tính và Web, nên `dev` thêm file
vào danh sách đó thì sửa cả preset này. Xem [Phát hành](../project/release.md).

## Giới hạn hiện tại

Cập nhật mục này khi một giới hạn được xử lý hoặc phát sinh thêm.

- Chưa có nút biểu cảm: vòng biểu cảm chỉ mở bằng phím.
- `export_path` của preset `Android` là đường dẫn thử cũ; lệnh build ở trên ghi đè nó.
- Mới thử bản debug. Chưa thử bản release có khóa ký, chưa xuất AAB, `version/code` vẫn là 1.
- CI và workflow phát hành chưa build Android.
- Chưa có preset iOS; code đã nhận diện `mobile` nhưng chưa thử trên iOS.
