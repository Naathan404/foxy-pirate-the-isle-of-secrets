extends Node3D
## Shows the persistent placed-key state. Receiving a key is handled separately.

const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")
const KEY_IDS: Array[StringName] = [&"key_ember", &"key_tide", &"key_flora", &"key_gale"]
const KEY_LABELS := ["Ember / Lava", "Tide / Sea", "Flora / Swamp", "Gale / Ice"]

@export_range(0.0, 0.4, 0.01, "suffix:m") var bob_amplitude_meters: float = 0.12
@export_range(0.1, 2.0, 0.05, "suffix:Hz") var bob_frequency_hz: float = 0.45

var _elapsed_seconds: float = 0.0
var _ring_rest_heights: Array[float] = []
var _debug_checks: Dictionary[StringName, CheckBox] = {}

@onready var _surface_glows: Array[MeshInstance3D] = [
	$EmberSurfaceGlow,
	$TideSurfaceGlow,
	$FloraSurfaceGlow,
	$GaleSurfaceGlow,
]
@onready var _rings: Array[Sprite3D] = [
	$EmberRing,
	$TideRing,
	$FloraRing,
	$GaleRing,
]
@onready var _veins: Array[MeshInstance3D] = [
	$EmberVein,
	$TideVein,
	$FloraVein,
	$GaleVein,
]
@onready var _interactions: Array[NpcInteractionArea] = [
	$EmberInteraction,
	$TideInteraction,
	$FloraInteraction,
	$GaleInteraction,
]


func _ready() -> void:
	for ring: Sprite3D in _rings:
		_ring_rest_heights.append(ring.position.y)
	for index: int in KEY_IDS.size():
		_interactions[index].interaction_requested.connect(
			_on_interaction_requested.bind(KEY_IDS[index])
		)
	GameManager.stone_table_key_changed.connect(_on_key_changed)
	_refresh_state()
	if DEVELOPMENT_TOOLS.available():
		_mount_debug_controls()


func _process(delta: float) -> void:
	_elapsed_seconds += delta
	for index: int in KEY_IDS.size():
		var ring := _rings[index]
		if not ring.visible:
			continue
		var phase := TAU * float(index) / float(KEY_IDS.size())
		ring.position.y = (
			_ring_rest_heights[index]
			+ sin(_elapsed_seconds * TAU * bob_frequency_hz + phase) * bob_amplitude_meters
		)


func _refresh_state() -> void:
	for index: int in KEY_IDS.size():
		var key_id := KEY_IDS[index]
		var placed := GameManager.has_stone_table_key(key_id)
		_rings[index].visible = placed
		_veins[index].visible = placed
		_surface_glows[index].visible = placed
		_interactions[index].set_interaction_enabled(not placed)
		if _debug_checks.has(key_id):
			_debug_checks[key_id].set_pressed_no_signal(placed)


func _mount_debug_controls() -> void:
	var controls := VBoxContainer.new()
	add_child(controls)
	var hint := Label.new()
	hint.text = "Placed keys (saved at the next campfire save)"
	controls.add_child(hint)
	for index: int in KEY_IDS.size():
		var key_id := KEY_IDS[index]
		var check := CheckBox.new()
		check.text = KEY_LABELS[index]
		check.button_pressed = GameManager.has_stone_table_key(key_id)
		check.toggled.connect(_on_debug_toggled.bind(key_id))
		controls.add_child(check)
		_debug_checks[key_id] = check
	DEVELOPMENT_TOOLS.mount(self, "Stone Table", controls)


func _on_key_changed(key_id: StringName, _placed: bool) -> void:
	if KEY_IDS.has(key_id):
		_refresh_state()


func _on_interaction_requested(_interactor: Player, key_id: StringName) -> void:
	if not GameManager.has_stone_table_key(key_id):
		GameManager.set_stone_table_key(key_id, true)


func _on_debug_toggled(placed: bool, key_id: StringName) -> void:
	GameManager.set_stone_table_key(key_id, placed)
