class_name BoardQuestStep
extends Resource
## One objective of a board posting. A posting's steps are done in order.

enum Kind {
	## Defeat any enemy in `enemies`, or any enemy at all when the list is empty.
	HUNT,
	## Pick up `item` after the step starts; keeping it is not required.
	GATHER,
	## Bring `item` to the board, which takes it.
	DELIVER,
	## Use the campfire of `room`.
	VISIT,
	## Defeat the marked enemy that waits in `room`.
	BOUNTY,
}

@export var kind := Kind.HUNT
@export var objective: String
@export_range(1, 100) var amount := 1
@export var item: BaseItem
@export var enemies: Array[MonsterNote] = []
## Where the step happens. The world map marks it, and the posting waits until Foxy has been
## there. Required for VISIT and BOUNTY, optional otherwise.
@export_file("*.tscn") var room: String


func get_text() -> String:
	return tr(objective).format({"count": amount})


func matches_enemy(entry: MonsterNote) -> bool:
	var base: MonsterNote = entry.counts_as if entry != null else null
	return enemies.is_empty() or entry in enemies or base in enemies
