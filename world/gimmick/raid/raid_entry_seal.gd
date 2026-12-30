class_name RaidEntrySeal
extends Node
## For a raid called by a pillar: while the raid waits, every exit except the door Foxy
## walked in through is already shut by its gate, so the only ways on are to fight or to
## turn back. Striking the pillar lets the RaidLockdown shut the entry too; everything opens
## when the lockdown opens its exits. A room whose raid is won keeps every exit open.

@export var lockdown: RaidLockdown
## Gate standing across each exit. Leave a slot empty for a side without an exit.
@export var up_gate: RaidBoulderGate
@export var right_gate: RaidBoulderGate
@export var down_gate: RaidBoulderGate
@export var left_gate: RaidBoulderGate

var _sealed_directions: Array[int] = []


func _ready() -> void:
	if lockdown == null or lockdown.room == null:
		push_error("RaidEntrySeal: assign a RaidLockdown that has its room set.")
		return
	lockdown.exits_opened.connect(_open_sealed_exits)
	# GameManager records the arrival door only after the room has run _ready().
	await get_tree().process_frame
	if not lockdown.is_cleared():
		_seal_all_but_entry()


func _seal_all_but_entry() -> void:
	var room := lockdown.room
	var entry_direction := _find_entry_direction(room)
	if entry_direction == 0:
		# Placed here by a load or a test, not through a door: there is no entry to keep.
		return
	var gates_by_direction: Dictionary[int, RaidBoulderGate] = {
		BaseRoom.UP: up_gate,
		BaseRoom.RIGHT: right_gate,
		BaseRoom.DOWN: down_gate,
		BaseRoom.LEFT: left_gate,
	}
	for direction: int in gates_by_direction:
		var gate := gates_by_direction[direction]
		if direction == entry_direction or gate == null or not (room.open_exits & direction):
			continue
		gate.set_closed_immediately()
		room.set_exit_sealed(direction, true)
		_sealed_directions.append(direction)


func _find_entry_direction(room: BaseRoom) -> int:
	var arrival_id: StringName = get_node("/root/GameManager").arrival_trigger_id
	if arrival_id.is_empty():
		return 0
	var trigger_ids: Dictionary[int, StringName] = {
		BaseRoom.UP: room.up_trigger_id,
		BaseRoom.RIGHT: room.right_trigger_id,
		BaseRoom.DOWN: room.down_trigger_id,
		BaseRoom.LEFT: room.left_trigger_id,
	}
	for direction: int in trigger_ids:
		if trigger_ids[direction] == arrival_id:
			return direction
	return 0


## The lockdown lowers every gate itself; this only lifts the seals set on arrival.
func _open_sealed_exits() -> void:
	for direction in _sealed_directions:
		lockdown.room.set_exit_sealed(direction, false)
	_sealed_directions.clear()
