# Potion carrying capacity

`Inventory` owns a separate carrying limit per `Potion.Kind`: HP defaults to 3,
SP to 5 and Dual Essence to 3 (`default_healing_potion_capacity`,
`default_stamina_potion_capacity`, `default_dual_essence_potion_capacity`).
Small and large bottles of one kind count together: 2 small HP + 1 large HP fills
the HP limit, without affecting SP or Dual Essence capacity.
Each kind/size combination keeps its own item ID and separate stack, up to its
resource's `max_stack`. Carrying limits do not merge stacks.

All additions use `Inventory.add_item()`, which returns unaccepted quantities.
`get_available_space()` and `can_add_item()` include both inventory space and the
potion limit. The existing pickup attraction therefore leaves full-kind potions
on the ground, retries after space becomes available, and supports partial pickup.
Starting items also respect the limit. Moving stacks does not change carried totals.
The player scene starts with 3 Healing, 2 Small Stamina, 1 Stamina and
3 Dual Essence potions; New Game's prologue empties the bag first.

The Inventory tab always shows a compact **Potion capacity** summary below the category
filters: health, stamina and Dual Essence icons with `carried/limit` counts. Small and large
bottles share each count. A full kind turns muted red; hovering explains the shared limit
and remaining space. Counts refresh through `Inventory.changed`, including upgrades, use,
pickups and save restoration. The summary is independent of the selected item and filter.
The existing item detail's `xquantity/max_stack` ribbon still describes its individual stack.
The summary occupies unused sidebar space without moving the filters, grid, details or loadout.

Dual Essence restores both HP and SP in one use. Small restores 2 HP / 200 SP;
large restores 5 HP / 500 SP, as configured in their resources. Both components
are required. A living player can consume it if either bar gains anything; when
both bars are full, no bottle is consumed. Each bar clamps to its own maximum.
Dual Essence uses the same capacity/upgrade API; its two sizes stack separately
with the resource's configured `max_stack` (currently 10).

Progression API on `Inventory`:

```gdscript
inventory.count_potions(Potion.Kind.HEALTH) # total small + large HP
inventory.get_potion_capacity(Potion.Kind.HEALTH)
inventory.upgrade_potion_capacity(Potion.Kind.HEALTH) # shared HP limit +1
inventory.upgrade_potion_capacity(Potion.Kind.STAMINA, 2)
inventory.set_potion_capacity(Potion.Kind.HEALTH, 5) # restore progression
```

Upgrades are independent per kind and apply to both sizes. Invalid kinds, nonpositive upgrades, limits
above 100000, and reductions below currently carried quantities are rejected.
Successful capacity changes emit `potion_capacity_changed(kind, new_capacity)`
and `changed`. `clear()` removes items but keeps upgraded capacities.

Capacity belongs to the inventory instance. Saving progression across player
recreation/game restarts and charging an NPC upgrade price are future integrations.
Restore capacities before adding saved items. These methods do not spend Gold.
Do not modify `slots` directly when adding items; use the inventory API.

## Main and secondary potion

`PotionComponent` owns two assigned resources: `equipped_potion` (the active/main
slot consumed by F) and `secondary_potion` (backup). In the Inventory tab,
`Set Main`/`Remove Main` and `Set 2nd`/`Remove 2nd` call these APIs directly.
Assigning a potion already in the opposite slot swaps the slots instead of
duplicating the assignment. Assignments do not reserve or remove inventory items.

`swap_potions()` exchanges the two references and emits both
`equipped_potion_changed` and `secondary_potion_changed` after committing the swap.
The `swap_potion` InputMap action defaults to R. Player handles it through the
same gameplay-input gate as drinking, so inventory/dialogue/death block it.

`equip_secondary_potion()`, `unequip_secondary_potion()`,
`is_secondary_equipped()`, and `get_secondary_quantity()` expose the backup API.
Both HUD sockets refresh counts on inventory changes. A depleted assigned potion
keeps its icon with a grey tint and count 0. When removing the last copy through
`remove_item` or `remove_from_slot`, Inventory emits `item_depleted(item_id)`.
If this was the main potion and the backup is usable, the two assignments swap
immediately. The backup stays intact until the next drink. Other items and empty
backups never trigger this change. Empty slots can also be swapped;
when both slots are empty, swapping returns false.

### HUD feedback

`PotionComponent.feedback_requested(kind, potion, restored)` reports selection of MAIN
or BACKUP, swaps, successful uses and rejected actions. `restored` is the actual
HP/SP gained as a `Vector2`, after clamping; failed actions do not consume stock.
The existing `potion_used` signal remains unchanged.

`PotionHudFeedback` shows a short message beside the potion sockets with the potion
icon, action, remaining count and actual restoration. The last bottle receives a
warning and either a backup promotion notice or the bound quick-select hint.
The USED event always identifies the consumed bottle. Empty/unassigned
slots, unavailable selections and already-full HP/SP each show a reason. A blocked
SP recovery is reported as unavailable rather than as a full bar. Repeated rejected
input is throttled; successful consecutive uses always refresh the latest quantity.
Sockets pulse on assignment/swap/use, and depleted counts turn red. Feedback fades
in real time, including during the wheel's slow motion or a paused Inventory.
The notification and wheel share `inventory_menu_theme.tres`, its label variants,
and `InventoryMenuFormat` number/key formatting. Notification paper and potion
loadout frame reuse the Inventory art; wheel slots reuse its filled, empty and
selected catalog frames with the same cream, ink and red palette.

## Quick selection wheel

The center stacks the potion name and availability in a centered VBox, so wrapped
names cannot overlap the count. `center_content_width` controls the text width;
the group recenters when its height changes. The name uses up to three lines.

The footer displays the existing cream/red R, right-mouse and Esc icons inline
with Main, Backup and Cancel. Its RichTextLabel keeps a centered two-line layout,
30 px icons and 22 px text in the inventory BodyLabel color. A custom swap binding
keeps its actual key name instead of incorrectly showing the R icon.

Tap R to swap assigned potions; hold R for 0.22 seconds to open the wheel at
18% game speed. Hover a stocked potion and release R to assign MAIN. Right-click
the hovered potion to assign BACKUP and close the wheel immediately. Releasing
R afterward does not also replace MAIN. Assigning a potion from the opposite
slot still swaps the two assignments through `PotionComponent`.

Empty slots cannot be equipped. Right-clicking an empty slot or the center leaves
the wheel open; release R at the center or press Esc to keep current equipment.
The right-click used for BACKUP is blocked from weapon input until the mouse
button is released, including the frame where the wheel closes.

The hovered wheel sector enlarges its icon/count, and the center shows available
quantity or an explicit empty warning. Attempting to assign an empty potion emits
unavailable feedback without changing either assignment. Canceling resets hover scale.

Inventory/dialogue/death/scene changes and focus loss cancel selection and
restore mouse state and time scale. `HitstopController` coordinates the held
slow-motion source with combat hitstop. The wheel uses separate scenes and
keeps the inventory layout unchanged.
