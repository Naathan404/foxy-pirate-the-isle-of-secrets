# Menu Inventory

Phím `inventory` (mặc định Tab) mở menu tạm dừng gồm bốn tab theo thứ tự **Inventory, Weapon, Charms, Journey**. Giao diện dùng asset trong `assets/ui/HUD_Fox/` và bám bố cục ảnh tham chiếu ở `docs/plans/inventory_references/`.

## Cấu trúc

Chuột phải vào ô vật phẩm, vũ khí hoặc bùa đang sở hữu để bật/tắt khóa yêu thích.
Biểu tượng ổ khóa hiện ở góc dưới bên trái, không che huy hiệu đang trang bị hay số
lượng. Khóa áp dụng theo loại nội dung, nên các chồng cùng vật phẩm dùng chung khóa
và kéo thả không làm mất khóa. Silas không nhận bán vật phẩm đang khóa; mở khóa từ
túi đồ trước khi bán. Khóa không chặn uống bình, dùng nguyên liệu, trang bị hay
cường hóa. Bản thiết kế và nội dung chưa sở hữu không có thao tác khóa.

Đồ yêu thích luôn đứng đầu danh sách trong các tab Inventory, Weapon và Charms,
kể cả khi lọc theo loại. Bật/tắt khóa cập nhật thứ tự ngay; trong mỗi nhóm vẫn giữ
thứ tự cũ. Với bùa, yêu thích được ưu tiên trước bùa mới nhận. Túi đồ chỉ đổi vị trí
hiển thị của ô, không đổi chỉ số ô dữ liệu dùng cho chọn đồ và kéo thả.

`Inventory.favorite_keys` là nguồn dữ liệu khóa, được lưu cùng tiến trình tại lửa
trại và giữ trong `PlayerSceneState` khi đổi phòng/hồi sinh. Khóa không thay đổi
Resource dùng chung. UI dùng `InventoryFavoriteBadge` cho biểu tượng và chuột phải;
`MerchantTransactionService.sell()` kiểm tra khóa trước mọi giao dịch.

| Thành phần | File |
| --- | --- |
| Khung, vòng đời mở/đóng, thanh tab | `gameplay/inventory/inventory_ui.tscn` / `.gd` (`InventoryUI`) |
| Tab Inventory | `gameplay/inventory/menu/items_tab.tscn` / `.gd` |
| Tab Weapon | `gameplay/inventory/menu/weapons_tab.tscn` / `.gd` |
| Tab Charms | `gameplay/inventory/menu/charms_tab.tscn` / `.gd` |
| Tab Journey | `gameplay/inventory/notes_tab.tscn` / `.gd` (giữ đường dẫn cũ vì test và tài liệu note dùng) |
| Ô lưới, chip lọc, nút tab, socket charm | `gameplay/inventory/menu/*.tscn` |
| Theme và font | `gameplay/inventory/menu/inventory_menu_theme.tres` |
| Số Gold, góc trên trái ở cả bốn tab | `gameplay/inventory/menu/gold_purse.tscn` / `.gd` (`InventoryGoldPurse`), đọc lại `GameManager.gold_wallet` mỗi lần menu làm mới |

Theme chỉ áp dụng cho menu. Font chính là Shadows Into Light (tiêu đề, tab, tên); Patrick Hand dùng cho nội dung dài và nhãn phụ; Reenie Beanie dùng cho tiêu đề mục kiểu viết tay. Shadows Into Light và Reenie Beanie thiếu glyph tiếng Việt nên fallback sang Patrick Hand rồi Unifont.

Cỡ chữ menu dùng chung với shop Silas và Tortuga: nội dung mặc định 21 px,
nhãn phụ 20 px, chỉ số vũ khí 26 px. Journal dùng nội dung 21 px và tiêu đề
mục 28 px. Các nhãn có override trong scene (giá, nguyên liệu, mô tả, nút và
so sánh Forge) cũng tăng tương ứng; phần mô tả dài và chỉ số giữ vùng cuộn.
Nút mua nhanh Silas dùng chữ 21 px trong hàng cao tối thiểu 32 px.

Khung chi tiết Silas tách họa tiết la bàn và nền giấy để nâng ảnh item lên trên,
mở rộng nền thông tin từ y=170 đến y=642. Vùng mô tả/hiệu ứng cao 176 px và vẫn
cuộn với nội dung dài; tên và hai nhãn nằm phía trên. Cụm mua/bán, chọn số lượng,
giá và thông báo giao dịch giữ nguyên vị trí, tách khỏi vùng cuộn.

Các cụm chữ sát nhau dùng `VBoxContainer` để tính chiều cao từ font thật:
`Summary`, `SkillContent` ở Weapon và `Detail/Footer`
ở Inventory, cùng `DetailHeading` trong `journal_detail.tscn` của Journal. Tên/trạng thái cách nhau 6–8 px;
các dòng skill cách 4 px.
Không gán lại vị trí cố định cho từng Label khi tăng font. Mô tả/chỉ số vẫn cuộn,
tên dài dùng dấu lược để không lấn icon hoặc dòng kế tiếp.

Bảng bên phải của Journal là component riêng `menu/journal_detail.tscn`
(`JournalDetailPanel`): `notes_tab.gd` giữ danh sách, bộ lọc và lựa chọn rồi gọi
`show_note()`, `show_locked()` hoặc `show_empty()`; nút `<` `>` phát
`step_requested` để lật sang mục kề bên trong bộ lọc hiện tại (vòng ở hai đầu).
Trang đã mở gồm tên, thẻ loại (Creature / Elite / Boss), HP và ATK, rồi vùng cuộn:
mô tả, Behavior, thẻ Field Tip và Spoils. Spoils đọc vật rơi, số lượng, tỉ lệ và
vàng gốc từ `EnemyData` của note (chưa tính Charm hay hệ số loot). Dải mờ dưới vùng
cuộn báo còn nội dung. Trang khóa và nhật ký chưa viết chỉ hiện một câu ở giữa.
Khung thẻ dùng kiểu `JournalTag` và `JournalTip` trong theme menu.

Tab Weapon được xếp để đọc hết không cần cuộn: cột trái là ảnh, tên, loại và mô tả
(22 px) của vũ khí đang chọn; cột giữa là lưới (tối thiểu 2 hàng) và khung Weapon
Skill cao hơn; khung phải là 8 chỉ số dạng lưới 2 cột (tên 16 px, giá trị 22 px,
icon 28 px) rồi Forge (tiêu đề 22 px, các dòng 18 px xếp nối tiếp) phía trên đường
kẻ, nút Equip dưới đường kẻ. Forge dài nhất hiện có (5 dòng) vẫn vừa khung; vùng cuộn
chỉ còn là dự phòng. Khung Weapon Skill ghép từ ba lát cắt của `Weapon Skill_Log.png`
nên kéo cao mà không méo mép giấy.

Asset tự tạo để bù phần còn thiếu, đều suy ra từ art có sẵn hoặc ảnh tham chiếu:

- `HUD_Fox/Journey/Journey_Icon_Selected.png`: icon Journal đổi sang màu tab đang chọn.
- `HUD_Fox/Journey/Creature_Icon.png`, `Boss_Icon.png`: icon lọc Journey, làm phẳng từ `assets/ui/Kraken_Icon.png` và `Monster_Emblem_Icon.png` theo màu icon HUD.
- `HUD_Fox/Charms/Charm_*_Icon.png`: sáu icon chỉ số charm cắt từ ảnh tham chiếu Charms.
- `HUD_Fox/Weapons/Action_Button_Blank.png`: nút Equip bỏ chữ để đổi nhãn theo trạng thái.

`Background_Animated.mp4` chưa được tích hợp; menu dùng nền tĩnh `Background.png`.

## Vòng đời và input

- Mở/đóng qua `GameManager.enter_inventory()` / `exit_inventory()`: tree tạm dừng, chuột hiện, đóng thì khôi phục chế độ chuột cũ. Chết, chuyển scene hoặc đổi Player gọi `close_inventory(true)`.
- API công khai giữ nguyên: `is_open()`, `open_inventory()`, `close_inventory(immediate)`, `toggle_inventory()`, `refresh()`; thêm `select_tab(tab)`.
- Esc (`ui_cancel`) hoặc nút Back đóng menu. PageUp/PageDown (`ui_page_up`/`ui_page_down`, action mặc định của Godot) chuyển tab; mũi tên di chuyển focus, Enter chọn. Không thêm action mới vào Input Map. Chưa hỗ trợ controller.
- Menu nằm ở CanvasLayer 15 để che HUD (≤ 10) nhưng dưới các panel shop/forge (20), blueprint (100) và màn chuyển cảnh (128).

## Phản hồi và hiệu ứng

- `menu/hover_feedback.gd` (`InventoryHoverFeedback.attach(control, visual)`): hover nâng nhẹ và sáng lên, nhấn nén xuống rồi bật lại khi thả; bấm nút đang bị vô hiệu thì nút lắc. Gắn cho tab, chip lọc, ô lưới, socket, ô loadout, nút hành động và nút Back.
- `menu/menu_fx.gd` (`InventoryMenuFx`): `pop` (bật vào từ nhỏ), `stagger_in` (lưới hiện lần lượt), `shake` (từ chối), `burst` (tia lấp lánh `menu/sparkle_burst.tscn` vẽ trên lớp `FxLayer`).
- Mở menu: nền loang mực từ giữa với viền đỏ (`menu/ink_reveal.gdshader`), khung bật vào, các tab rơi xuống lần lượt và trang hiện tại chạy `play_intro()`. Đóng: mực thu lại, khung mờ đi. Đốm than bay nhẹ trên nền khi menu mở.
- Chuyển tab: banner đỏ rơi xuống, tia lấp lánh ở tab, trang mới trượt vào từ phía tab cũ.
- Chọn mục: icon lớn pop; phía sau có glow nhịp thở (`menu/icon_glow.gdshader`, chạy bằng `TIME` của shader nên không tốn tween). Equip/gán thành công có tia lấp lánh tại ô thay đổi; bị từ chối thì nút hành động lắc kèm lý do.
- Thời lượng và độ lớn chỉnh trong Inspector của `InventoryUI` (nhóm Interaction Feedback) và các export của từng component.

## Tab Inventory

- Lưới hiển thị đúng các ô thật của `Inventory`, mỗi ô UI giữ `slot_index` thật. Bộ đếm `XX/YY` là số ô đang dùng / tổng số ô túi.
- Bộ lọc: All, Consumable, Material, Quest Item theo `GlobalConstants.ItemType`; **Ammunition** là item có `item_id` trùng `AttackData.ammo_id` của một vũ khí trong collection hoặc đang sở hữu (hiện là Wooden Arrow). Item thuộc Ammunition không xuất hiện ở Consumable/Material. Item `EQUIPMENT` chỉ hiện ở All. Bộ lọc rỗng hiện thông báo.
- Kéo thả gọi `Inventory.move_item()`. Khi lọc, chỉ ô khớp bộ lọc hiển thị nên kéo thả vẫn dùng index thật (đổi chỗ, gộp stack giữa các ô đang thấy). Drag bị hủy khi đổi tab, đổi bộ lọc, đóng menu hoặc mất focus cửa sổ.
- Panel chi tiết: icon, tên, loại (băng đỏ), số lượng stack `xN/max` (băng tím), mô tả cuộn được. Với potion hiện tổng bình đang mang / sức chứa theo loại (bình nhỏ và lớn dùng chung giới hạn).
- Potion loadout chỉ có hai ô Main (F) và Secondary (R). Nút `Set Main`/`Remove Main` và `Set 2nd`/`Remove 2nd` gọi trực tiếp `PotionComponent` với đúng semantics: gán Main đẩy Main cũ xuống Secondary; gán bình đang ở ô đối diện thì hoán đổi; bỏ Main thì Secondary được đẩy lên. Item không phải potion không có nút gán. Bình đã gán nhưng hết vẫn hiện icon mờ và số 0. Bấm vào ô loadout chọn ô túi chứa bình đó.

## Tab Weapon

- Hai bộ lọc **Vũ khí / Weapon** và **Bản thiết kế / Blueprints** dùng cùng chip icon và
  dải đỏ đánh dấu lựa chọn như tab Bùa. Chọn một mục để xem trang bị hoặc công thức đã mở;
  bấm lại mục đang chọn giữ nguyên lựa chọn. Bản thiết kế vẫn xem được sau khi đã chế tạo
  và không chiếm ô túi.
- Chọn công thức để xem vũ khí, kỹ năng và icon nguyên liệu với số **Có / Cần**, dấu đủ/thiếu.
  Nguyên liệu đọc từ `tortuga_catalog.tres`, áp dụng giảm giá khi lò rèn đã xây như quầy Tortuga;
  cập nhật khi túi hoặc cờ công trình thay đổi. Đây là phần xem nguyên liệu, không thu tiền,
  chế tạo hay trang bị vũ khí từ bản xem trước. Phí vàng được báo tại quầy chế tạo của Tortuga.
- Danh sách lấy từ `WeaponController.get_owned_weapons()`, nhận diện theo instance. Bộ đếm là số vũ khí sở hữu / số mục trong collection. UI không cấp vũ khí, không đổi forge, blueprint vẫn độc lập.
- Cột trái giới thiệu vũ khí đang chọn; dòng loại ghi thêm "Equipped" nếu đang trang bị. Ô có mỏ neo trong lưới là vũ khí đang trang bị, khung kem là vũ khí đang chọn.
- Chỉ số tính từ đòn thường kèm forge: Damage, Attack Speed, Crit Rate, Crit Damage, Chaos Gain, Range, Knockback, Stagger. Khi vũ khí đang chọn chưa trang bị, mỗi chỉ số khác vũ khí đang trang bị hiện ▲/▼ kèm mức chênh (mọi chỉ số đều càng cao càng tốt); tooltip ghi rõ so với vũ khí nào. Mỗi chỉ số forge khác mặc định có một dòng (▲ lợi, ▼ bất lợi). Panel Weapon Skill đọc `secondary_attack` (phím, thời gian giữ, cooldown, SP, đạn).
- Equip gọi `WeaponController.equip()`; nút bị vô hiệu khi đã trang bị, đang tấn công hoặc Player không ở trạng thái đổi vũ khí được, kèm lý do.

## Tab Charms

- Ba socket: Space ở trên, Q bên trái, E bên phải; tên phím đọc từ Input Map. Socket đích có dấu và chữ "Target", socket khóa có ổ khóa và chữ "Locked". UI không mở socket.
- Danh sách lấy từ `CharmRegistry` theo thứ tự đăng ký. Charm Prototype/Disabled chỉ hiện khi đã sở hữu (ví dụ nhờ công cụ debug). Charm chưa sở hữu hiện mờ với ổ khóa. Bộ lọc All/Active/Passive. Bộ đếm là số charm sở hữu / số charm hiển thị trong catalog.
- Panel chi tiết hiện Cost, Cooldown, Type, Chance, Socket, Status và mô tả hiệu ứng. Chưa có dữ liệu rarity nên băng tím hiện trạng thái sở hữu.
- Trong bản phát hành, Equip/Unequip gọi `CharmSocketManager.equip_charm()` và `unequip_charm()`. Manager kiểm tra vùng an toàn khi bấm. Khi test trong editor, nút này dùng đường debug cho charm đã sở hữu và mở các ô cần thiết theo thứ tự Q → E → Space. Chọn một socket rồi chọn charm trong lưới. Muốn đổi charm ở ô đang dùng, tháo charm cũ trước.

## Tab Journey

- Chỉ đọc `MonsterNote` trong mảng `notes` của `notes_tab.tscn`, giữ thứ tự authored. Lọc All/Creatures/Bosses theo `layout`; entry boss có huy hiệu boss.
- Entry khóa hiện ổ khóa; khi chọn chỉ hiện `???` và gợi ý tìm note/diary, không lộ tên, ảnh hay nội dung. Entry đã mở hiện ảnh, tên, máu/sát thương từ `enemy_data` và các mục mô tả, hành vi, chiến thuật, cốt truyện (boss). Entry không có portrait dùng icon item note/diary.
- Trạng thái mở vẫn do `NoteProgress` (`user://monster_notes.save`) quản lý; nhặt note/diary/rương mở entry như trước, kể cả khi túi đầy.

## Persistence

Menu không thêm hệ thống lưu mới. Inventory, potion loadout, vũ khí và charm vẫn chỉ được giữ qua `PlayerSceneState` khi chuyển scene; chỉ Journey có file lưu riêng.
