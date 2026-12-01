# Item data contract

Items are authored as `.tres` resources under `data/items/` and are referenced
directly by inventories, enemy drops, weapons and merchant catalogs.

- Every item has a unique, non-empty `item_id`, icon, display name, description
  and positive `max_stack`.
- Potions use a `Potion` subclass, `CONSUMABLE` type and positive effect values.
- Each merchant offer has a unique `offer_id`. Multiple buy offers can reference
  the same item (for example, single arrows and a five-arrow bundle), but only
  one offer per item may have a positive `sell_price`.
- Current enemy drops are merchant sell offers. Add a sell offer when adding a
  new enemy drop intended for Silas.

## Gathering materials

World pickups fit the visible icon into `ItemPickup.icon_size_meters` (default 1.2 m
on the longest side), preserving aspect ratio. Transparent padding is excluded using
cached image bounds, so different source resolutions do not change loot size. This
affects the world sprite only; inventory and merchant icons keep their original textures.
Special reward showcase scaling still applies after this common base size.

- `fiber.tres` uses `Fiber.png`; destructible grass and seaweed drop Fiber.
- `pebble.tres` uses `Pebble.png`; destructible stones drop Pebble.
- Destructible trees and fallen logs drop Wood Log. Coconut palms keep their Coconut
  drop and include Wood Log in `DestructibleProp.additional_drop_items`.
- Gathering props roll once at 50%, dropping one of each configured item on success.
  Additional drops share that roll rather than increasing the chance of any loot.
- Castaway Cove sets `BaseRoom.destructible_drop_chance_cap` to 0.03, limiting gathering
  prop loot rolls there to 3%, including props instantiated at runtime.
  Other rooms default to a cap of 1.0 and respect each prop's authored chance.
- Fiber, Pebble and Wood Log stack to 10. Silas sells each for 30 coins and buys each
  for 1 coin, using the existing stock rotation and tent discount rules.

## Breakable cargo

`world/biomes/coral_valley/objects/cargo_1.tscn` and its `cargo_2` / `cargo_3`
variants use the three `props/cargo_x.png` textures, cropped with AtlasTexture to
exclude transparent padding. Each is 2 m wide, has 2 HP, a movement collider and
a larger attack HurtBox. They inherit hit flash, smoke and wood fragments from
`DestructibleProp`; breaking immediately disables blocking and prevents duplicate loot.

`CargoProp` rolls three independent rewards once on destruction: 40% for 2–3 gold,
10% for one Small Healing Potion and 10% for one Small Stamina Potion. Multiple
rewards can drop together. In Silas's hub tent, all five cargo instances override
each reward chance to 3% (gold, healing and stamina roll independently). Cargo in
other scenes keeps the default chances. The gathering-material cap is separate. Coins use
`GoldPickupPool`; potions use the normal `ItemPickup` scatter and collection flow.
Potion spawning is deferred until the broken movement collider is disabled.

Run `test/item_data_test.gd` after changing item, weapon, enemy-drop or Silas
catalog data. The test intentionally does not require every item to be used:
future content may be authored before it has a consumer.

Charm pickups are authored under `data/items/charms/`, one per Charm in
`gameplay/charms/charm_data/`. All 25 are currently playable and can be collected.
Each item references its `CharmData` through `BaseItem.charm` and may be used by
existing item pickup and chest drop flows. Collecting it starts the Charm unlock presentation and grants ownership through
the player's registry at absorption, without using an inventory slot. Already-owned
Charm pickups are removed when encountered. A chest whose guaranteed drop (`chance = 1`) is a
Charm lays it out again on each visit while Foxy does not own it. Missing or unavailable Charm definitions
leave the pickup in the world; prototype and disabled Charms cannot be granted through
this flow. See `charm_unlock_presentation.md` for the sequence. Ownership follows the existing Charm progression
and scene-transition mechanisms.
