# Master Tortuga: Craft and Forge

`gameplay/npcs/master_tortuga/master_tortuga_npc.tscn` contains the stationary NPC and its `TortugaPanel`. The NPC puts down his tools, says his Dialogic greeting, then opens the panel. Closing it starts the farewell before he returns to work. The scene is placed beside the forge in `world/biomes/hub/map/castaway_cove.tscn`.

## Cốt truyện và luồng gặp hiện hành

Theo [Narrative Context](../../lore/FOXY_PIRATE_NARRATIVE_CONTEXT_2026-12-07_LOCALIZED.md),
GDD ngày 08/12/2026 §2.2 và §9.6: Tortuga từng rèn vũ khí cho những người cần chúng,
là thợ rèn trứ danh nhưng luôn muốn làm tốt hơn. Ông đắm tàu, bị Blubberbeard bắt giam
và ép rèn vũ khí. Lời nguyền giữ lại lý trí và tay nghề, biến đam mê thành chấp niệm hoàn hảo.
Ông tiếp tục rèn ngay khi kẻ giam giữ đã tha hóa, dần quên mình đang rèn cho ai.
Được cứu không lập tức chữa được chấp niệm. Giọng ông ngắn, cộc, nghiêm túc với chất lượng.

GDD vẫn viết giải cứu sau boss; **code hiện tại cho cứu trong quá trình khám phá Coral**.
Tại `room_33`, `tortuga_cell_story.gd` xử lý gặp qua song sắt (biến thể có/chưa có chìa),
mở ngục và lời cảm ơn (biến thể có/chưa có bản thiết kế). Pico P08a nối sau cuộc gặp đầu,
P08b nối sau giải cứu và lời cảm ơn, đều trong phòng ngục. Các biến thể không phải cảnh
bổ sung bắt buộc. Sau món vũ khí đầu tiên ở `room_33`, ông ngỏ ý về Castaway Cove sống; từ đó ông phục vụ ở cả
Hub và lò rèn ngục.

Lò rèn có lời chào theo thứ tự ưu tiên: `tortuga_after_boss.dtl` một lần sau khi hạ Blubberbeard (cờ
`tortuga_after_boss_heard`), rồi ba câu cốt truyện trong `FIRST_GREETINGS` (sương, thanh kiếm, ký ức),
mỗi câu một lượt ghé. Nghe đủ ba câu thì lời chào mới ngẫu nhiên. Lời kết thường là `farewell.dtl`. Câu tiếc món đồ (`farewell_unfinished.dtl`)
chỉ được chọn nếu đã chế tạo/cường hóa thành công; không nói như vừa làm
xong khi người chơi chỉ mở rồi đóng quầy.
Note riêng là `data/notes/tortuga_forge_journal.tres`, giữ dấu `---` chia các giai đoạn.

## Spine presentation

The NPC and shop portrait share `assets/spine/master_tortuga/tortuga_skeleton.tres`.
The world NPC loops `forge`. Interaction starts the greeting immediately and
plays `put_down_talk` alongside it at its authored speed, with a short pose blend.
`talk_idle` then loops through the shop visit and farewell. `talk_to_forge` plays once after farewell before
returning to `forge`. Interaction stays disabled during both transitions;
dialogue owns the player lock from the interaction frame.
`put_down_hammer` and `put_down_tongs` are individual artist clips; they are
already included in the full `put_down_talk` transition and are not appended.
The shop uses a live 2D Spine portrait that continues animating while paused.
Craft and Forge queue `talk_to_forge` (sped up by `prepare_speed`), two complete `forge` cycles,
`put_down_talk`, and looping `talk_idle` on Spine's native animation queue. The wait is about
3.7 s. `tortuga_forge_progress.gd` covers the action button with a filling bar, the weapon icon
heats up, and each blow (`hammer_struck`) adds sound and sparks. Only after the last cycle
does the service charge and grant the crafted weapon or roll/show Forge choices.
Tabs, selection, repeat clicks and normal close stay locked while working.
Forced close cancels unfinished work without payment; a paid choice still follows
the existing refund rule. The result can appear while the queued return motion
continues. The portrait fits the body in one reference talk pose, excluding tools
and effects from its size calculation. Scale and anchor stay fixed across clips;
the shell, anvil and hammer may reach past the avatar frame.

A crafted weapon is shown by `tortuga_weapon_reveal.tscn`: it slams down white-hot, cools into its
own colours and is named, then any press sends it back to the weapon sheet. A press during the
entrance skips ahead. The weapon is already paid for and owned when the reveal starts. A faint
copy of it is drawn while Tortuga works, so the first craft does not hitch on shaders or lettering.

Once the panel has finished opening, the room behind it stops being drawn (`_set_room_drawn`) until
it starts to close, and the panel itself is hidden while the reveal covers it.

World size and blend time are adjustable on `Visual` (`TortugaSpineVisual`).
The fixed artwork anchor keeps tools from moving the whole NPC between clips.
Each world `forge` impact emits a subtle warm refraction wave at the `fx_flash`
bone. The authored impact is at the start of the clip and each native loop;
talk clips, paused gameplay and offscreen impacts emit no wave. An active combat
or reward shockwave takes priority. The Visual's Hammer Shockwave exports tune
the effect (default 0.36 s, 80 px radius, 0.005 distortion).
Each impact also plays one of three soft anvil taps with a random pitch
(0.9–1.1). It is at full volume within 3 m of Foxy, fades out, and is silent from
7 m; tune this with the Visual's Hammer Sound exports. The files come from
`tools/audio/make_tortuga_anvil_sounds.py`.
`SpineGroundDepth` keeps below-root details such as the dropped tongs above the
foot plane in the depth buffer. It changes depth only, retaining artwork placement,
scene occlusion, additive effects and the native Spine shadow pass.
See `assets/spine/master_tortuga/README.md` to regenerate after an artist re-export.

## Craft

The Craft tab lists unlocked blueprints from `data/forge/tortuga_catalog.tres`, including weapons already crafted and the starter Dagger. The counter shows unlocked blueprints / recipes. Selecting an owned weapon replaces the Craft material list with an "Already crafted" summary, its equipped/ready status, and Inventory/Forge guidance. Only uncrafted blueprints show crafting requirements; Forge continues to show its own costs. A crafted weapon carries the anvil badge and the equipped weapon the anchor badge, as in the Inventory; the status line under the name also says "Blueprint", "Crafted" or "Equipped". Selecting one shows its base stats and the gold and material requirements. A successful transaction checks payment, deducts it and grants the weapon without equipping it. The blueprint remains unlocked, while the action becomes a disabled "Crafted" for an owned weapon. A failed grant refunds payment. A recipe with no cost shows "No cost" instead of empty chips.

The selected weapon's detail pane follows the Inventory menu Weapon tab: combat stats, current Forge attributes and the weapon skill appear in a scrollable view. An uncrafted Blueprint uses base values; an owned weapon uses its active Forge. Stat names, icons and Forge field labels come from `InventoryWeaponsTab`, so the two screens stay in sync. The editable layout is `gameplay/forge/tortuga_weapon_details.tscn`.

### Panel layout

`tortuga_panel.tscn` uses the Inventory menu theme, background ink, tab buttons, catalog slots and Back button, so the forge reads as part of the same menu family:

- Left: Master Tortuga's portrait, a line of dialogue for the current tab and the player's gold.
- Middle: the Craft or Forge list, then the cost chips (`tortuga_cost_chip.tscn`). Each chip shows carried / required with a ✓ or ✕ and a red frame when it is short.
- Right: the weapon sheet, then the reason line and the action. When the action is disabled, the reason lists what is missing, for example "Missing 80 gold, 5 Crab Claw".
- Forge mood: orange ink rim, coal glow behind the portrait, rising embers and a short orange flash when the hammer lands (a craft, a roll or an applied Forge).

Controls: mouse; Page Up / Page Down switch tabs; arrow keys move between slots; Enter / Space press the focused slot or button; Tab, Esc or Back leaves. All tweens run while the game is paused, the same as the Inventory.

The source for the prototype recipes is the [Weapons tab of the balance sheet](https://docs.google.com/spreadsheets/d/1GFGub8L-NBznHdhdoDl4mzo-B9xavXrR2RNTXG-1DmU/edit?gid=740360440#gid=740360440):

| Weapon | Gold | Materials |
| --- | ---: | --- |
| Dagger | 0 | Starter weapon; no materials |
| Bow | 100 | Hermit Shell ×5, Crab Claw ×5 |
| Thunderpike | 250 | Crab Claw ×2, Hermit Shell ×1, Coral ×5 |

Storm Bow, Thunderpike, Meteor Staff and Hellfire Blunderbuss are implemented as craftable non-starter weapons. Dagger is the starter and normally appears as already owned. Their blueprint items unlock the corresponding Craft recipes when collected; see [weapon blueprints](../weapons/weapon_collection.md#blueprint-pickups). Meteor Staff currently costs 250 gold, 5 Fireflies Tails and 5 Coral. Hellfire Blunderbuss costs 300 gold, 4 Gunpowder Bags and 2 Cannonballs. The debug-only **Debug: Supplies** button gives sample materials and gold for testing.

## Forge

The Forge tab lists owned weapons. Pressing **Forge** pays once and draws two distinct weighted results from the existing shared `WeaponForgePool`. The panel hides while `TortugaForgePopup` runs the choice:

1. **Spread.** Eight face-down cards are dealt in two rows of four (`tortuga_forge_deck_card.gd`; the back is drawn by `tortuga_forge_card_back.gd` from shared UI art). The player picks any two; pressing a picked card again puts it back. After the second pick there is a short window (`LOCK_SECONDS`) to undo it.
2. **Reveal.** The other cards slide off (top row up, bottom row down) and the two picked cards move to the middle and flip. The cards are blind: they reveal the two results already rolled at payment, so the spread does not change drop odds.
3. **Choice.** Each face (`tortuga_forge_card.tscn`) shows the forge name, what it replaces, its description and a "now → new" comparison of every affected stat (`tortuga_forge_comparison.gd`, `tortuga_stat_row.tscn`). Changed stats come first, labelled "▲ better" or "▼ worse" as well as colored. For windup, recovery and Stamina cost, a lower value is better. **Take this** replaces the weapon's single active Forge and updates its collection entry.
4. **Keep it**, on the small old-effect card at the bottom-left, leaves the weapon unchanged for an extra fee of half the roll's gold, rounded up (`TortugaService.KEEP_FEE_RATIO`). The roll's gold and materials stay spent. The card is hidden when the weapon has no Forge yet, and the button is disabled when the player cannot pay.

The player cannot close the panel (Esc, Back) or switch tabs until deciding; the popup says why. The decision is applied before the result animation plays, and all buttons lock after the first press, so a double click cannot apply or charge twice.

`close_panel(true)` (used when the NPC leaves the tree, for example on a scene change) cannot wait for a choice. If a paid roll is still open, it calls `TortugaService.refund_forge_roll()` to return that roll's gold and materials before closing, so the payment is never lost.

Each Forge roll costs **20 Gold + 2 units of one randomly rolled material**. The game rolls a requirement for each weapon and shows it before payment. Refreshing inventory, changing tabs or selecting another weapon keeps that requirement stable for the visit. Completing a Forge rolls a fresh requirement for the next attempt; each material has equal probability, so consecutive rolls can match.

| Weapon | Random material pool |
| --- | --- |
| Dagger | Skeleton Bone or Crab Claw |
| Bow | Gunpowder Bag or Hermit Shell |
| Thunderpike | Venom Vine or Ghost Cloak |
| Meteor Staff | Hard Stone or Fire Slime |
| Hellfire Blunderbuss | Gunpowder Bag or Hard Stone |

`TortugaRecipe.forge_material_options` holds these alternatives. Craft recipes keep their existing costs. Restoring the existing forge uses the level-2 reforge price, **15 Gold + 2 units**, while Craft keeps its 10% repair discount. `TortugaCatalog.forge_gold_by_level` and `forge_material_amount_by_level` also record level 3 (**15 Gold + 1 unit**) for future progression; there is no new level-3 upgrade UI. Payment occurs when the pair is rolled, and forced-close refunds return exactly the material rolled for that attempt.

`data/forge/pending_economy.json` records the sheet's currently unavailable materials, charms, Hellfire Blunderbuss ammunition and Forge material options for Greatsword, Hellfire Blunderbuss, Frost Staff and Blood Staff. It is configuration only, not runtime content. Future weapons randomly roll one listed material and use the catalog's level quantities.

Blueprint/weapon ownership, inventory and Forge changes participate in the existing save system; see [Save/Load](../../systems/save_system.md). Blueprint pickup locations are documented in [weapon collection](../weapons/weapon_collection.md).

`test/tortuga_test.gd` is no longer in the repository. Check Tortuga by playing `world/biomes/hub/map/castaway_cove.tscn` (he stands by the forge on the east road): greeting, Craft with and without materials, Forge, the choice popup, leaving with Esc or Back, and talking to him again.
