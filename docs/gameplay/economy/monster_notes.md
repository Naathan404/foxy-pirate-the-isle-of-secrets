# Sổ quái và phần thưởng rương

Tab **Journey** của menu Inventory hiển thị các `MonsterNote` thành lưới ở giữa và thông tin ở panel bên phải, có bộ lọc All/Creatures/Bosses. Entry khóa hiện ổ khóa; khi chọn chỉ hiện `???`, không lộ tên, ảnh hay nội dung. Mỗi note có ID duy nhất, ảnh, mô tả, dữ liệu quái tùy chọn và bố cục quái thường hoặc boss. Scene của tab vẫn là `gameplay/inventory/notes_tab.tscn`; xem thêm [Menu Inventory](equipment_inventory.md).

## Tạo note

1. Tạo hoặc nhân bản resource `MonsterNote` trong `data/notes/`.
2. Điền `note_id` duy nhất và ổn định, tên, ảnh, mô tả và các mục thông tin. Chọn `layout` là `MONSTER` hoặc `BOSS`; gán `enemy_data` nếu muốn hiển thị chỉ số từ dữ liệu quái.
3. Tick `unlocked` nếu muốn mở sẵn mặc định. Bỏ tick để khóa mặc định.
4. Mở `gameplay/inventory/notes_tab.tscn`, chọn node `Notes`, thêm resource vào mảng `Notes`. Thứ tự trong mảng là thứ tự hiển thị. Lưu scene.

Thứ tự hiện tại: mỗi quái thường đứng ngay trước bản elite của nó, theo thứ tự gặp (Crab, Hermit
Crab, Barrel, Coral Skeleton, Misty Skeleton), rồi tới boss (Tide, Ember, Flora, Gale). Lưới có 4 cột để mỗi hàng
chứa trọn hai cặp; khi thêm quái hãy thêm cả cặp.

Mọi entry khóa mặc định. Các mô tả hiện tại là nội dung khởi đầu cần được designer rà soát.

Entry elite dùng **cùng ảnh chân dung** với quái thường cùng loại; chỉ huy hiệu elite (`Elite_Icon.png`)
phân biệt chúng ở lưới Journey, trang chi tiết và thông báo mở khóa.

## Cách mở khóa

| Loại | Cách mở khóa |
| --- | --- |
| Quái thường và quái elite | Tự mở khi tiêu diệt loại đó **lần đầu** (kể cả quái rơi xuống vực). |
| Boss | Nhặt **Boss Diary** rơi sau khi hạ boss. Giết boss không tự mở entry. |

Mỗi scene quái gán entry của mình ở nhóm **Journal → Journal Entry** của `EnemyBase`
(`journal_entry`); quái mới phải gán trường này, nếu không sẽ không mở được gì. Entry layout
`BOSS` bị bỏ qua ở đây. Mười loại đã gán: Crab, Hermit Crab, Barrel, Coral Skeleton, Misty Skeleton và bản
elite của từng loại. Firefly, Mushroom và Venom Vine (mới chỉ có trong scene test) chưa có
entry.

### Thông báo mở khóa

`NoteProgress.discover(note)` mở khóa và phát signal `discovered` đúng một lần cho mỗi entry;
khôi phục save, New Game và `set_unlocked()` không phát. `JournalUnlockToast`
(`gameplay/player/hud/journal_unlock_toast.tscn`, nằm trong `PlayerHUD`) nghe signal này và
hiện thẻ nhỏ "NEW KNOWLEDGE UNLOCKED" ở góc trên bên phải (ngay dưới bảng debug; chỉnh vị trí bằng offset của node `Banner`) gồm chân dung, tên và loại entry (Creature / Elite /
Boss). Nhiều entry mở cùng lúc hiện lần lượt. Thời gian và chuyển động chỉnh trong nhóm
Timing, Motion của scene. Nền `assets/ui/HUD_Fox/Journey/Knowledge_Toast_Paper.png` được tạo
từ `Weapon Skill_Log.png` (bỏ đường kẻ đáy); các hoa văn và icon còn lại là asset sẵn có.

### Kính lúp và popup đọc toàn trang

Mỗi trang đã mở khóa có huy hiệu kính lúp (`gameplay/inventory/menu/journal_reader_badge.tscn`)
nằm giữa đường kẻ trang trí, ngay trên hàng `< Mục x / y >`. Chỉ bấm chuột vào kính lúp mới mở
`JournalReader` (`journal_reader.tscn`). Popup phủ cả Inventory, dùng cùng nền, đốm lửa
(`menu_embers.tscn`, dùng chung với Inventory) và nhắc phím Esc. Trong popup chỉ cuộn được
(con lăn hoặc thanh cuộn). Esc (`ui_cancel`) đóng popup, còn Inventory vẫn mở. Popup chặn mọi
phím và nút tay cầm khác (Tab, PageUp/PageDown, phím điều hướng). Bấm ra ngoài trang giấy hoặc
vào nhắc phím Esc cũng không có tác dụng. Popup là `CanvasLayer` cao hơn menu chứa nó một lớp.
Khi tab Journey bị ẩn, tab tự đóng popup.

Bố cục: trang quái và boss đặt chân dung, tên, phân loại, máu, sát thương, mô tả, hành vi, mẹo
và chiến lợi phẩm ở cột trái, còn Câu chuyện ở cột phải. Trang đồng hành và bùa đặt kỷ vật ở cột
trái (bùa thêm Dấu ấn), nội dung ghi chép ở cột phải. Hai cột cuộn riêng. `JournalPageText`
dựng tiêu đề, đoạn văn, thẻ mẹo và chiến lợi phẩm cho cả trang nhỏ lẫn popup.

Trang mới: `NoteProgress.discover()` đánh dấu trang là chưa đọc. Kính lúp của trang đó phát
sáng bằng shader hào quang của thanh Chaos (`chaos_halo.gdshader`, đổi màu theo icon trong
material của scene) và phóng to thu nhỏ theo nhịp, cho đến khi người chơi mở popup của trang
lần đầu (`NoteProgress.mark_read()`). Khôi phục save và `set_unlocked()` không đánh dấu chưa
đọc. Danh sách được lưu trong `monster_notes.save` và section `notes` của save slot (khóa
`unread`). Save cũ không có khóa này được coi là không có trang mới.

## Boss Diary và phần thưởng khi hạ boss

`data/items/quest/boss_diary.tres` là item hiển thị cho các entry có layout `BOSS`, dùng icon Boss Diary. Khi tạo `MonsterNote` cho boss, nhập cốt truyện ở trường `Story`; nội dung xuất hiện trong mục **The Story** ở trang boss. Các trường mô tả, hành vi và chiến thuật vẫn có thể dùng như trước.

Bốn entry đã được tạo sẵn và thêm vào tab Journey: `data/notes/diary_ember.tres`, `diary_tide.tres`, `diary_flora.tres` và `diary_gale.tres`. Mỗi entry đang khóa mặc định và liên kết với item `data/items/quest/diary_<vùng>.tres` có tên riêng cho popup, cùng icon Boss Diary. Cập nhật chân dung, tên boss, cốt truyện và thông tin chiến đấu khi nội dung được quyết định. Để đổi item hiển thị cho entry, chỉnh trường `Pickup Item`; để trống thì dùng Note hoặc Boss Diary mặc định theo layout. Item tùy chọn phải bật `Opens Note` để không bị nhặt nhầm như vật phẩm thường khi thiếu entry.

`diary_tide.tres` là trang của Captain Blubberbeard (item hiển thị "Blubberbeard's Diary"): chân dung, tiểu sử theo lore trong `gameplay/bosses/blubberbeard/README.md`, ghi chú chiến đấu và mẹo. Sửa chiêu thức theo phase thì cập nhật cả trang này. Bốn mục dùng khóa dịch `BOSS_NOTE_BLUBBERBEARD_DESCRIPTION`, `_BEHAVIOR`, `_STRATEGY` và `_STORY`. Mục Câu chuyện là bốn trang nhật ký của hắn (Narrative Context §6.1); giữ dấu `---` giữa các trang như nhật ký NPC.

Boss Diary rơi từ rương thưởng boss: thêm entry vào mảng `Reward Notes` của
`BossRewardChest` (Blubberbeard: `gameplay/bosses/blubberbeard/reward_chest.tscn` với
`diary_tide.tres`). Save không giữ pickup ghi chú: khi phòng dựng lại rương đã mở, rương bày lại
trang nào Foxy chưa mở khóa rồi tự biến mất. Rương đấu lại (`rematch_reward_chest.tscn`) không
có nhật ký. Không
gán item Boss Diary đơn lẻ vào drop thường vì pickup cần tham chiếu entry để biết phải mở gì.

## Cấu hình Treasure Chest

Chọn instance rương trong scene và chỉnh Inspector:

- **Gold Burst:** `gold_min` và `gold_max` là khoảng vàng ngẫu nhiên. Đặt cả hai bằng 0 để không rơi vàng.
- **Item Drops → Item Drops:** thêm phần tử `ChestItemDrop`, chọn `item`, `quantity` và `chance` (0–1). Mỗi phần tử được xét độc lập một lần khi mở rương.
- **Item Drops → Note Drops:** thêm `ChestNoteDrop`, kéo resource `MonsterNote` vào `note`, đặt `chance` (0–1). Không cần nhập ID thủ công.
- `loot_origin_offset` điều chỉnh vị trí bắt đầu rơi của item và note theo tọa độ local của rương.

Không đặt entry quái thường hoặc elite vào rương nữa: chúng mở bằng cách tiêu diệt quái. Rương vẫn hỗ trợ `Note Drops` cho nội dung ghi chú khác.

Rương có thể rơi vàng, nhiều loại item và nhiều note cùng lúc. Các phần thưởng được tung ra khi rương mở; note chỉ mở khóa khi người chơi nhặt tờ tương ứng. Item thường vẫn cần chỗ trống trong túi.

Đặt note trong `Note Drops`, không đặt item Note hoặc Boss Diary chung trong `Item Drops`: pickup cần tham chiếu `MonsterNote` để biết phải mở entry nào. Một pickup chỉ gán item chung mà không gán trường `note` sẽ không thể nhặt.

## Nhặt note và lưu tiến trình

Note sử dụng icon item Note và popup nhặt item thông thường, nhưng không chiếm ô túi và có thể nhặt khi túi đầy. Note trùng vẫn được nhặt, hiện popup và không làm mất trạng thái đã mở. Một `ItemPickup` đặt trực tiếp trong scene cũng có thể gán trường `note` vào một resource `MonsterNote` để hoạt động như vậy.

`NoteProgress` lưu các trạng thái ghi đè theo `note_id` vào `user://monster_notes.save`. Khi chưa có ghi đè, checkbox `unlocked` trong resource quyết định trạng thái mặc định. Không đổi ID của note đã phát hành nếu chưa có bước chuyển đổi dữ liệu lưu. File này vẫn được ghi ngay khi mở note; [save slot](../../systems/save_system.md) giữ bản sao trong section `notes`, New Game reset và Continue ghi đè trạng thái theo save. Trạng thái mở rương chưa được lưu.

Có thể mở hoặc khóa qua API:

```gdscript
NoteProgress.set_unlocked(&"crab", true)
NoteProgress.set_unlocked(&"crab", false)
```

Hàm trả `false` nếu ID rỗng hoặc không ghi được file. Nếu ghi file thất bại, trạng thái vẫn hoạt động trong phiên hiện tại và engine báo warning. Thay đổi qua API không sửa resource gốc.

## Kiểm tra

Chạy `godot --headless --path . --script res://test/chest_note_test.gd`. Kiểm tra thêm trong game bằng cách cấu hình rương có vàng, item và note; mở rương, nhặt note khi túi đầy, xem popup và entry trong sổ, rồi khởi động lại để xác nhận trạng thái lưu.

## Nhật ký NPC và kiểm soát tiết lộ

Cốt truyện NPC theo [Narrative Context](../../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
GDD gửi ngày 08/12/2026. Các nhật ký đối chiếu khát vọng ban đầu với chấp niệm hiện tại:
Silas từ kiếm vàng cho cuộc sống tốt hơn sang tích trữ; Tortuga từ rèn cho người cần
vũ khí sang tìm hoàn hảo; Pico từ vui cùng thủy thủ đoàn sang sợ bị bỏ lại.
Giữ dấu `---` giữa các giai đoạn, không gộp chúng thành một mô tả liên tục.

Đã có resource `silas_old_ledger.tres`, `tortuga_forge_journal.tres` và
`pico_captain_log.tres` trong `data/notes/`, dùng khóa dịch VI/EN, khóa mặc định.
Hiện chưa có tham chiếu từ scene/script trao nhận các resource này; việc có file không
đồng nghĩa người chơi đã nhận được. Nhật ký Pico mở khi nghe xong cảnh P06 sau lần nghỉ
đầu tiên ở lửa trại `room_05` (cờ `pico_p06_heard`; save đã mở cổng được cấp im lặng).
Không tự mở khóa cả ba hoặc dùng nhật ký Pico để tiết lộ trước mốc ba Ancient Key.
