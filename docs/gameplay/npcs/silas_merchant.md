# Business logic: Silas merchant

Silas is a merchant NPC fixed at the position authored in each map. His script handles
dialogue, the shop, and opening and closing animations. `BaseNpc` handles shared
interaction, physics/FSM, and Dialogic lifecycle.

## Cốt truyện hiện hành

Nguồn: [Narrative Context](../../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
đồng bộ GDD ngày 08/12/2026, §2.2 và §9.5. Silas là cư dân bản địa từng buôn bán với
người đến đảo cầu phép màu. Ông từng kiếm vàng để sống tốt hơn, nhưng lời nguyền khiến
ông quên mục đích ấy và chỉ muốn tích thêm. Giữ được lý trí không có nghĩa miễn nhiễm lời nguyền.
Silas khôn lỏi, thực dụng, niềm nở khi thấy lợi nhuận; ông nhặt hàng và bùa của người đã mất
để bán lại. Tương phản giữa sổ ghi chép cũ và cách buôn bán hiện tại cho thấy sự biến chất.

Trong code, P05a của Pico nối sau lần đầu nói chuyện với Silas, trước mở quầy;
P05b nối sau lượt ghé đầu tiên, khi quà Charm và hướng dẫn gắn đã xong; ngay trong phòng Silas.
Sau Blubberbeard, Silas dùng `after_blubberbeard.dtl`, cờ `silas_after_blubberbeard_heard`.
Chưa có tuyến SILAS_KEY_02/03/04 theo số chìa; không mô tả chúng là đã triển khai.
Note riêng là `data/notes/silas_old_ledger.tres`; các đoạn `---` phân chia từng giai đoạn.

## 1. Ownership and data

| Component | Responsibility |
| --- | --- |
| `gameplay/npcs/silas/silas_npc.tscn` | Scene, colliders, and Spine visual. |
| `gameplay/npcs/silas/silas_npc.gd` | Merchant flow, animation, and interaction gating. |
| `data/npcs/silas_npc_data.tres` | Dialogue timelines and zero movement speed. |
| `data/merchants/silas_catalog.tres` | Offers, prices, and traded items/weapons. |
| `gameplay/merchant/silas_progress_store.gd` | First meeting and bow purchase progress. |

`SilasNpcData` sets `move_speed = 0.0`. Silas does not move or change locations
when the player interacts with him.

Fiber and Pebble keep their existing base buy/sell prices of 30/1. Wood Log and the
other materials listed in the balance sheet cost 20/5 each, except Crab Claw at 10/3. They participate in the normal rotating buy stock;
Silas accepts their sale even when they are not in the current buy selection.

## 2. Interaction flow

```text
sleep_idle -> interaction -> wake_up + greeting -> talk_loop
  |-- first meeting -> mark met_silas -> Pico P05a -> open shop
  `-- returning greeting          -> open shop

Close shop -> farewell -> wake_to_sleep -> sleep_idle
  `-- first visit -> gift + equip lesson (if any) -> queue Pico P05b (once)
```

Dialogue begins immediately while `wake_up` plays at authored speed. Native Spine
queues blend into `talk_loop`, which continues during dialogue and shopping.
After farewell, `wake_to_sleep` finishes before interaction becomes available again.
The fixed foot anchor and prompt position do not follow animated chest movements.

The world visual (`silas_spine_visual.gd`) and live shop portrait (`silas_portrait.gd`)
share `assets/spine/silas/silas_skeleton.tres`. The portrait fits the bounds of one
full talk loop once, preserving scale and aspect ratio while the shop pauses gameplay.
See the asset folder's README for the Spine 3.8-to-4.3 conversion command.

### Giao diện cửa hàng

`gameplay/merchant/silas_shop_panel.tscn` dùng theme, nền mực, nút tab, khung
slot, panel chi tiết và nút Back của Inventory, nên cửa hàng trông cùng một hệ
với menu. Điểm riêng của chợ đen: đèn lồng chập chờn cạnh chân dung Silas, viền
mực màu hổ phách và bụi vàng bay lên.

- **Trái:** chân dung, lời thì thầm theo tab và số vàng đang có.
- **Giữa:** lưới hàng (`silas_shop_slot.tscn`) và số ô túi đang dùng. Mỗi ô có
  giá dưới icon; vùng hàng cao 444 px, hiện đủ 3 hàng (12 món mua) mà không cuộn.
  Trạng thái luôn có chữ hoặc dấu, không chỉ dựa vào màu:
  `✕ 50` là không đủ tiền, `Owned` là vũ khí đã có, `No deal` là món Silas
  không mua.
- **Phải:** chi tiết món, bộ chọn số lượng, tổng giá, nút Buy/Sell và một dòng
  phản hồi.

Luật hiển thị:

- **Mũi tên và đạn Shotgun chọn theo số món**, mặc định 4; tổng tiền dùng bảng giá
  số lượng trong catalog. Các hàng khác vẫn chọn số gói. Một gói là `trade_amount` món:
  giá đơn vị ghi "8 G per 5",
  còn dòng gợi ý dưới nút ghi số món thực nhận hoặc giao ("You receive 15 Wooden
  Arrow."). Nút `+` dừng ở mức tối đa
  mà ví, chỗ trong túi hoặc giới hạn mang potion cho phép.
- **Chọn nhanh số lượng:** hàng `Quick: 1 / 10 / 50 / MAX` đặt số lượng ngay lập tức;
  `− / +` chỉnh từng món với tên/đạn, từng gói với hàng khác. Các mức vượt giới hạn
  hiện tại bị vô hiệu hóa.
  MAX dùng giới hạn tiền, chỗ trong túi và mức tối đa 99 gói mỗi giao dịch;
  ở tab Sell dùng số gói đang mang. Tổng giá/gợi ý cập nhật ngay, chỉ nút Buy/Sell
  mới thực hiện giao dịch. Hàng chọn nhanh ẩn với món độc nhất hoặc hàng không giao dịch.
- **Dòng phản hồi:** lý do bị chặn (thiếu vàng, túi hoặc túi potion đầy, bán
  theo gói, ví đầy) được ưu tiên trước kết quả giao dịch vừa rồi, rồi mới tới gợi
  ý. Thành công còn hiện toast ở cuối màn hình.
- **Tab Sell** gom mỗi loại item thành một ô với tổng số đang mang; hàng Silas
  mua đứng trước, hàng không mua đứng sau. Lựa chọn theo `item_id`, nên bán hết
  một stack không làm chọn nhầm món khác.
- **Bấm nhanh:** lần bấm thứ hai trong `trade_repeat_guard_seconds` (0,18 s) bị
  bỏ qua, để double click không mua hay bán hai lần. Mọi giao dịch vẫn đi qua
  `MerchantTransactionService`.
- **Điều khiển:** chuột; Page Up / Page Down đổi tab; phím mũi tên di chuyển giữa
  các ô; Enter / Space chọn; Esc, Tab hoặc Back rời cửa hàng (Tab không mở túi đồ cùng lúc). Nút `Debug: Reroll Stock`
  chỉ hiện trong bản debug.

## 3. Placing Silas on a map

1. Instance `SilasShopPanel` and `Silas` as siblings. Update `shop_panel_path`
   (default `../SilasShopPanel`) if their hierarchy changes.
2. Place Silas so his capsule touches the ground. This is his fixed map position.
3. Check that Silas stays there during and after shop interactions.

Use `world/hub/scenes/hub.tscn` to check collision and terrain.
Foxy spawns at `y = 10` in the Hub/test map and falls to the ground.

## 4. Thêm hoặc sửa hàng của Silas

Không có registry item toàn cục. Resource được tham chiếu trực tiếp.

1. Tạo item `.tres` dưới `data/items/<nhóm>/`, với `item_id` không rỗng và
   duy nhất, icon, `display_name`, mô tả và `max_stack > 0`.
2. Potion phải kế thừa đúng lớp Potion, có type `CONSUMABLE` và mọi chỉ số hồi
   phục dương.
3. Tạo `MerchantOffer` trong `data/merchants/silas_catalog.tres`. Mỗi offer cần
   `offer_id` duy nhất. Nhiều offer có thể dùng chung một item để bán theo gói,
   nhưng chỉ một offer của item đó được có `sell_price > 0`. Với weapon,
   `offer_id` phải đúng bằng `weapon_id`.
4. Chọn `buy_price` và/hoặc `sell_price`. Giá bằng 0 nghĩa là phía giao dịch đó
   bị tắt. `trade_amount` phải lớn hơn hoặc bằng 1; weapon chỉ bán một lần.
5. Nếu thêm enemy drop mà người chơi cần bán cho Silas, thêm sell offer tương
   ứng. Nếu thêm ammo cho bow, `ammo_id` của normal và secondary attack phải
   trỏ tới item tồn tại.
6. Chạy `gameplay/merchant/silas_merchant_test.gd`.

Xem thêm [item_data.md](../economy/item_data.md) cho contract đầy đủ.

### Buy stock pool

`silas_catalog.tres` is the source pool. All offers with `buy_price > 0` are
eligible for the Buy tab. `guaranteed_buy_offer_ids` lists offers that appear on
every visit. `random_buy_offer_count` draws that many distinct offers from the
remaining pool at each restock; a value of `0` keeps the old behavior and
shows every buy offer. The current setup always shows Wooden Arrow, Shotgun Shell and the two
small potions, then draws 8 other offers. `max_random_charm_offers = 3` caps the draw at three
Charms total, with no separate quota for active or passive Charms. Remaining slots draw other
goods; a stock may contain fewer than three Charms. The pool contains 3 active and 20 passive
Charms, priced 75–150 G. A zero Charm cap disables this limit for other catalogs.

The roll creates a temporary catalog. Hidden offers have `buy_price = 0` in that
catalog, so the transaction service rejects purchases even if their IDs are
passed directly. Their `sell_price` stays intact: the Sell tab still accepts
configured items held by the player. Stock is unlimited for visible items; the
roll changes availability, not quantity. The source resource is never modified.

**Owned charms are skipped.** Charms are one-time purchases, so `SilasNpc` passes the offer
IDs of every charm Foxy already owns to `roll_buy_stock(..., excluded_offer_ids)`. They never
take one of the drawn slots; guaranteed offers are unaffected. The filter applies when a stock
is drawn, so a charm gained afterwards still shows as owned until the next restock.

### Restock: when the stock changes

`SilasProgressStore` holds the stock in memory for the play session and it is not written to
`silas_progress.save`. The stock never changes while it is on screen; a restock trigger only
marks it stale and the next visit draws a new one (`SilasRestockSchedule` decides the triggers):

| Trigger | Rule |
| --- | --- |
| New area | First arrival in each biome folder (`res://world/biomes/<area>/`) of the run, reported by `GameManager` after a scene transition. Returning to an area already visited does not count, so crossing between two areas cannot farm rerolls. |
| Play time | After a random stretch of real play time, drawn between `restock_min_seconds` (360) and `restock_max_seconds` (720) on the store, then drawn again. Menus, the shop and scene loading pause the tree, so they do not count. No timer is shown. |

Between triggers the stock stays the same however often the player returns, so the player has
to keep checking on Silas to catch new goods. New Game and Continue clear the stock and the
visited areas. `SilasNpc.reroll_shop_stock()` and the debug button still force a redraw.

### Dialogue and subtle restock feedback

Silas is a stationary native giant hermit crab. He retains reason and personality, but the
Mist Curse has amplified his desire for wealth into endless hoarding. His chest-shell
contains salvaged goods; paying customers matter more to him than their allegiance.
Dialogue is localized in both English and Vietnamese.

`silas_npc_data.tres` configures the first-meeting timeline and three pools: 10 returning
greetings, 3 fresh-shipment greetings and 6 farewells. The first meeting introduces Silas,
his salvage trade and the suggestion to explore and check back. Returning lines cover the
Mist Curse, his shell, dead pirates' Charms, gold and the changing stock. He never claims
he will leave his stall. The existing single greeting/farewell paths remain fallbacks.

`SilasProgressStore.next_dialogue_path` draws each pool without replacement and prevents an
immediate repeat at the cycle boundary. Bags survive leaving/re-entering the room in the
current session. New Game/Continue reset them; save formats are unchanged.

The NPC resolves the visit's stock **before** choosing its greeting and holds that catalog
until the shop opens. `has_new_shipment` compares sorted available offer IDs with the last
catalog the player saw. A timer/area trigger alone, a no-op reroll, and the very first stock
do not qualify. A changed catalog selects a shipment greeting and shows a red **New shipment**
ink stamp beside the Buy section heading. Successfully opening the shop marks the stock seen;
failed opens do not consume the notice. The stamp settles, holds briefly, then fades, and is
dismissed when switching to Sell with either mouse or keyboard. Debug rerolls use the same
comparison and stamp. There is no countdown or global restock popup.

The Buy footnote reads: “New shores. Fresh salvage. Check back after your travels.”
`silas_shipment_stamp.gd` exposes the hold/fade durations. Dialogue text lives in
`dialog/npcs/silas/timelines/`; edit pool paths in `SilasNpcData` to extend the rotation.
Dialogic registers the additional timelines in `project.godot` under
`dialogic/directories/dtl_directory`.

## 5. Lưu hiện tại và cách reset

`SilasProgress` là autoload nhỏ, không phải SaveManager chung. Nó ghi một file
binary Godot tại `user://silas_progress.save`:

| Key | Ý nghĩa |
| --- | --- |
| `met_silas` | Đã hoàn thành `first_meeting`; lần sau dùng `greeting`. |
| `bow_purchased` | Không cho mua weapon Bow lần hai. |
| `welcome_charm_claimed` | Foxy đã chọn quà Charm lần gặp đầu; không tặng lại. Save cũ thiếu key này đọc là `false`. |

Mặc định cả hai là `false`. Sau first meeting, `mark_met_silas()` ghi file; sau
khi mua Bow, `mark_bow_purchased()` ghi file. Lưu không bao gồm vàng, inventory,
vị trí Player, map state, NPC khác hoặc world drop.

Để gặp lại Silas như lần đầu trong bản hiện tại, đóng game rồi xóa file
`user://silas_progress.save`, sau đó mở game lại. Trên Windows, đường dẫn thường
là `%APPDATA%\\Godot\\app_userdata\\foxy-pirate-the-isle-of-secret\\silas_progress.save`.
Để lấy đường dẫn chính xác trên máy đang chạy, in:

```gdscript
print(ProjectSettings.globalize_path("user://silas_progress.save"))
```

Xóa file reset **cả** `met_silas` lẫn `bow_purchased`; hiện không có reset UI
hoặc reset riêng từng flag. Không chỉnh tay binary save. Công cụ debug sau này
nên gọi API reset rõ ràng của SaveManager, không truy cập field private của
`SilasProgress`.

## 6. Những việc chưa giải quyết

1. **Save system toàn game:** đã có ([Save/Load](../../systems/save_system.md)). Hai
   flag của Silas nằm trong section `merchant` của save; New Game reset và Continue
   ghi đè chúng qua `reset_progress()` / `apply_save_data()`. `silas_progress.save`
   vẫn được ghi ngay khi đổi để giữ tương thích; chưa có bước bỏ hẳn file riêng này.
2. **Stock và economy:** bể hàng được rút một lần mỗi lượt chơi và có thể đổi
   bằng hàm hoặc nút debug; chưa có giới hạn số lượng, restock theo ngày,
   price modifier, buyback hoặc state riêng cho từng offer.
3. **World persistence:** collected items, defeated enemies, and map state do not survive restart.
   Silas uses his authored scene position whenever the map loads.
4. **Nhiều merchant:** chưa có abstraction cho stock/profile chung. Chỉ tách
   component khi merchant thứ hai có nhu cầu thực sự; không đưa luật riêng của
   Silas vào `BaseNpc`.
5. **Silas placement:** after Hub terrain changes, check his position and collision.
6. **UI reset và QA tools:** khi có menu debug/save slots, thêm action reset
   được xác nhận rõ và test migration/reset. Không buộc tester phải tìm thư mục
   `user://`.

## 7. Tests to keep

Run `godot --headless --path . --script gameplay/merchant/silas_merchant_test.gd -- --transactions-only`
to check transactions and shop scene loading separately from NPC visuals. This covers
both ammunition price tables, four-item defaults, exact granted counts and tent discounts.

- `gameplay/merchant/silas_merchant_test.gd`: trading, catalog UI, farewell,
  stationary placement, and interaction after closing.
- Visual smoke in `world/hub/scenes/hub.tscn`: Silas placement, dialogue,
  and shop flow.


### Balance sheet prices

Wooden Arrows and Shotgun Shells use individual item counts in the buy selector,
defaulting to **4 items** when selected. Both remain guaranteed stock with no buyback.

| Item count | Wooden Arrows (Gold) | Shotgun Shells (Gold) |
| ---: | ---: | ---: |
| 1 | 2 | 5 |
| 4 (default) | 8 | 20 |
| 5 | 8 | 24 |
| 10 | 16 | 48 |
| 20 | 30 | 92 |

Shotgun shells cost 5 Gold individually; packs of 5 and 10 save 4%, and a pack of
20 saves 8%, before the merchant tent discount.

`MerchantOffer.buy_quantity_prices` defines these pack prices. For other counts,
combine the largest configured packs first, then single items (6 arrows cost 10 Gold).
The transaction service, total, bag capacity checks and purchase feedback use the
same item count and price calculation. Other goods retain bundle-based quantities.

Small/large Health Potions
cost 25/50 and sell for 2/5, Stamina Potions cost 20/35 and sell for 2/5, and Dual
Essence Potions cost 30/60 and sell for 3/6. These are base catalog prices; the
existing restored merchant tent still discounts purchases by 10%.

Silas does not buy Cursed Stones from the player.

The sheet's unavailable content is recorded in `data/forge/pending_economy.json`;
no placeholder items or charms are registered. “Cỏ dại” maps to Misty Swamp Weed,
and “Dây leo” maps to Venom Vine (`venom_vibe.tres`).

## 8. Chợ đen đầu tiên (`room_35`)

Lần gặp đầu tiên diễn ra ở `room_35`, nằm trên đường chính giữa `room_02` và `room_03`/`room_17`.
Chi tiết luồng cutscene, hướng dẫn cửa hàng và việc giữ cửa: xem mục `room_35` trong
[coral_valley_layout.md](../../world/coral_valley_layout.md).

Phần code dùng chung nằm ở `SilasNpc`:

- `wake_for_cutscene()` / `sleep_after_cutscene()` cho cảnh kịch bản cần Silas thức mà không mở shop.
- `SilasNpcData.first_farewell_timeline`: lời chia tay của lần mở cửa hàng đầu tiên (thay cho
  nhóm chia tay thường và lời đồn ngọc).

Quà gặp mặt: sau khi đóng cửa hàng lần đầu (dù có mua hay không), Silas nói `welcome_charm_timeline`, rồi `charm_gift_choice.gd`
(`gameplay/charms/progression/charm_gift_choice.gd`) hiện ba thẻ `RewardCard` từ
`SilasNpcData.welcome_charms` (Skull Cracker, Momentum Strike, Shadow Remnant): khống chế,
tấn công và gây sát thương sau khi lướt. Hướng dẫn dưới thẻ dùng icon chuột trái và Space; quay lại bằng
chuột phải hoặc Escape theo binding hủy, đều có icon trong màn hình xác nhận.
Game tạm dừng khi chọn quà. Chọn một thẻ bằng chuột hoặc nhấn Space trên thẻ đang xem sẽ làm tối và mờ
phần còn lại, giữ riêng thẻ đã chọn rõ nét và hỏi xác nhận. Người chơi có thể nhận hoặc
quay lại chọn; nhấn Space hoặc nút nhận mới cấp quà, Enter không xác nhận.
Charm được cấp qua `charm_registry.set_owned`, Silas nói
`welcome_charm_equip_timeline` (cách gắn vào socket, nhìn feedback trên HUD) rồi mới chào tạm biệt.
Camera giữ nguyên góc zoom suốt cảnh quà (chỉ trả lại khi chào tạm biệt xong). Sau lời chào,
`silas_charm_equip_guide.gd` hiện thẻ nhiệm vụ "EQUIP YOUR CHARM" (dùng tracker của Pico), khóa lối
ra của phòng và tạm coi phòng là safe location cho tới khi Foxy tự gắn Charm vào socket.

`first_meeting.dtl` là bài hướng dẫn cửa hàng; lời tự giới thiệu của Silas nằm ở
`black_market_intro.dtl`. Flag `silas_black_market_intro_seen` ghi lại cutscene đã xem. Ba timeline
mới được đăng ký trong `project.godot` (`dialogic/directories/dtl_directory`).

### Lều Silas ở Hub khi ông đi buôn

`HubSilasTentGate` (`world/biomes/hub/objects/hub_silas_tent_gate.gd`, node `SilasTentGate` trong
`castaway_cove.tscn`) điều khiển lối vào lều:

| Trạng thái | Điều kiện | Hành vi |
| --- | --- | --- |
| Đóng | Chưa gặp Silas ở `room_35` (kể cả trong lúc Pico hướng dẫn) | Lối vào tắt; chạm vào thì Foxy đọc mảnh vải ghim trên lều: Silas đang đi buôn ở Coral Valley (`silas_tent_closed.dtl`) |
| Mở lại | Đã gặp Silas (`has_met_silas`) | Lối vào mở. Lần đầu về Hub sau đó, camera lia và zoom tới lối vào lều, Foxy nói có người vừa trở về từ chuyến đi buôn (`silas_tent_returned.dtl`), đặt cờ `silas_tent_return_seen` |

Save cũ đã gặp Silas sẽ xem cảnh mở lại một
lần khi vào Hub. Hai timeline nằm ở `dialog/world/silas_tent/` và được đăng ký trong
`project.godot`.
