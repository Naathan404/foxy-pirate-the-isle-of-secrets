class_name PlatformWalkways
extends Node3D
## Makes every moving platform of a room safe to stand on. Each deck carries a rope rail on its
## four sides, every dock has a gate, and a pair opens only while a resting deck touches it. Foxy
## can neither walk nor dash into the water, and a puzzle cannot be skipped by dashing across.
##
## Keep it below the platforms in the scene tree: it reads where they stopped this tick.

const RAIL_POST_HEIGHT_METERS := 1.0
const POST_INSET_METERS := 0.18
## A deck reports where it was one physics step ago, so its gates wait this long after it stops.
const SETTLE_TICKS := 2
const DECK_SHAPE_PATH := ^"CollisionShape3D"

@export var platforms: Array[MovingPlatform] = []
## Edges of shores and fixed piers the platforms stop at.
@export var docks: Array[DockGate] = []

var _decks: Array[Deck] = []
var _dock_fences: Array[RopeFence] = []


func _ready() -> void:
	if platforms.is_empty():
		push_error("PlatformWalkways: assign the moving platforms.")
		set_physics_process(false)
		return
	for platform in platforms:
		_decks.append(_build_deck(platform))
	for dock in docks:
		var fence := RopeFence.new()
		dock.add_child(fence)
		_dock_fences.append(fence)
	_refresh()


func _physics_process(_delta: float) -> void:
	var changed := false
	for deck in _decks:
		deck.still_ticks = 0 if deck.platform.is_traveling() else deck.still_ticks + 1
		var resting := deck.still_ticks > SETTLE_TICKS
		if resting != deck.resting:
			deck.resting = resting
			changed = true
	if changed:
		_refresh()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	for deck in _decks:
		deck.platform.set_boarded(player != null and deck.carries(player))


func _refresh() -> void:
	var gates: Array[DockGate] = docks.duplicate()
	for deck in _decks:
		if deck.resting:
			gates.append_array(deck.gates)
	var open: Array[DockGate] = []
	for i in gates.size():
		for j in range(i + 1, gates.size()):
			if gates[i].mates_with(gates[j]):
				open.append(gates[i])
				open.append(gates[j])
	for i in docks.size():
		_set_gate(docks[i], docks[i] in open)
		_draw_ropes(_dock_fences[i], [docks[i]])
	for deck in _decks:
		for gate in deck.gates:
			_set_gate(gate, gate in open)
		_draw_ropes(deck.fence, deck.gates)


func _set_gate(gate: DockGate, open: bool) -> void:
	if gate.is_open() and not open:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			gate.clear_threshold(player)
	gate.set_open(open)


func _draw_ropes(fence: RopeFence, gates: Array[DockGate]) -> void:
	var spans: Array[PackedVector3Array] = []
	for gate in gates:
		if not gate.is_open():
			spans.append(_inset_span(fence, gate))
	fence.draw_ropes(spans)


## The rope line of an edge, pulled back onto the floor, in the fence's space.
func _inset_span(fence: RopeFence, gate: DockGate) -> PackedVector3Array:
	var corners := gate.get_corners()
	var along := (corners[1] - corners[0]).normalized() * POST_INSET_METERS
	var back := gate.global_basis.x.normalized() * POST_INSET_METERS
	var to_fence := fence.global_transform.affine_inverse()
	return PackedVector3Array(
		[to_fence * (corners[0] + along - back), to_fence * (corners[1] - along - back)]
	)


func _build_deck(platform: MovingPlatform) -> Deck:
	var body := platform.platform
	var shape_node := body.get_node(DECK_SHAPE_PATH) as CollisionShape3D
	var deck := Deck.new()
	deck.platform = platform
	deck.shape_node = shape_node
	deck.half_size = (
		(shape_node.shape as BoxShape3D).size * shape_node.global_basis.get_scale() * 0.5
	)
	# Rails ride on the deck but keep their own scale when the deck art is resized.
	var rails := Node3D.new()
	rails.name = "Rails"
	body.add_child(rails)
	rails.global_transform = Transform3D(
		Basis.IDENTITY, shape_node.global_position + Vector3.UP * deck.half_size.y
	)
	var half := deck.half_size
	for side in 4:
		var along_x := side % 2 == 0
		var gate := DockGate.new()
		gate.width_meters = (half.z if along_x else half.x) * 2.0
		var yaw := side * PI * 0.5
		gate.rotation.y = yaw
		gate.position = Vector3(half.x * cos(yaw), 0.0, -half.z * sin(yaw))
		rails.add_child(gate)
		deck.gates.append(gate)
	deck.fence = RopeFence.new()
	deck.fence.post_height_meters = RAIL_POST_HEIGHT_METERS
	rails.add_child(deck.fence)
	var corner := Vector3(half.x - POST_INSET_METERS, 0.0, half.z - POST_INSET_METERS)
	(
		deck
		. fence
		. draw_posts(
			[
				Vector3(-corner.x, 0.0, -corner.z),
				Vector3(corner.x, 0.0, -corner.z),
				corner,
				Vector3(-corner.x, 0.0, corner.z),
			]
		)
	)
	return deck


class Deck:
	var platform: MovingPlatform
	var shape_node: CollisionShape3D
	var half_size: Vector3
	var gates: Array[DockGate] = []
	var fence: RopeFence
	var resting := false
	var still_ticks := 0

	func carries(player: Player) -> bool:
		var offset := player.global_position - shape_node.global_position
		return absf(offset.x) <= half_size.x and absf(offset.z) <= half_size.z
