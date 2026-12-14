class_name MonsterNote
extends Resource
## One bestiary entry. Unlock defaults are authored here; runtime overrides live in the tab.

## Companions are the people Foxy travels with; Charms keep the memory a charm is made from.
enum Layout { MONSTER, BOSS, COMPANION, CHARM }

@export var note_id: StringName
@export var display_name: String = "New entry"
@export var unlocked: bool = false
@export var layout: Layout = Layout.MONSTER
## Elite creature rank, displayed separately from the portrait artwork.
@export var is_elite: bool = false
## Optional item presentation for this note; defaults to the standard note or boss diary.
@export var pickup_item: BaseItem
@export var portrait: Texture2D
@export var enemy_data: EnemyData
## Variants: hunts that ask for this creature also count defeats of this page's enemy.
@export var counts_as: MonsterNote
@export_multiline var description: String = ""
## Optional lore shown in the boss layout.
@export_multiline var story: String = ""
@export_multiline var behavior: String = ""
@export_multiline var strategy: String = ""
## Charm entries: the charm this page belongs to. It also decides when the page unlocks.
@export var charm: CharmData
## Companion entries: the story flag that unlocks the page once the player has met them.
@export var unlock_flag: StringName = &""
## Charm entries: one short line that lingers from the spirit's memory.
@export_multiline var imprint: String = ""
## Charm entries: title of the memory told in `story`.
@export var memory_title: String = ""
## Charm and creature entries: when and where the story happened, e.g. "Year 41 – Coral Valley".
@export var memory_date: String = ""
## Charm entries: Foxy's own thoughts, one to three sentences.
@export_multiline var foxy_note: String = ""
