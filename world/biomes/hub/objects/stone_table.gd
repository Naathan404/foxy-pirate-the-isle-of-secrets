extends Node3D
## Places carried keys and shows their persistent state on the table.

const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")
const KEY_IDS: Array[StringName] = [&"key_ember", &"key_tide", &"key_flora", &"key_gale"]
const KEY_LABELS := ["Ember / Lava", "Tide / Sea", "Flora / Swamp", "Gale / Ice"]
const KEY_ITEMS := {
	&"key_ember": preload("res://data/items/quest/key_ember.tres"),
	&"key_tide": preload("res://data/items/quest/key_tide.tres"),
	&"key_flora": preload("res://data/items/quest/key_flora.tres"),
	&"key_gale": preload("res://data/items/quest/key_gale.tres"),
}

@export_range(0.0, 0.4, 0.01, "suffix:m") var bob_amplitude_meters: float = 0.12
@export_range(0.1, 2.0, 0.05, "suffix:Hz") var bob_frequency_hz: float = 0.45

var _elapsed_seconds: float = 0.0
var _ring_rest_heights: Array[float] = []
var _debug_checks: Dictionary[StringName, CheckBox] = {}
var _debug_inventory_checks: Dictionary[StringName, CheckBox] = {}
var _inventory: Inventory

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
	GameManager.player_changed.connect(_on_player_changed)
	_bind_inventory(GameManager.inventory)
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
		var carried := _inventory != null and _inventory.has_item(key_id)
		_interactions[index].set_interaction_enabled(not placed and carried)
		if _debug_checks.has(key_id):
			_debug_checks[key_id].set_pressed_no_signal(placed)
		if _debug_inventory_checks.has(key_id):
			_debug_inventory_checks[key_id].set_pressed_no_signal(carried)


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
	var inventory_hint := Label.new()
	inventory_hint.text = "Carried keys (actual Inventory)"
	controls.add_child(inventory_hint)
	for index: int in KEY_IDS.size():
		var key_id := KEY_IDS[index]
		var check := CheckBox.new()
		check.text = KEY_LABELS[index]
		check.button_pressed = _inventory != null and _inventory.has_item(key_id)
		check.toggled.connect(_on_debug_inventory_toggled.bind(key_id))
		controls.add_child(check)
		_debug_inventory_checks[key_id] = check
	DEVELOPMENT_TOOLS.mount(self, "Stone Table", controls)


func _on_key_changed(key_id: StringName, _placed: bool) -> void:
	if KEY_IDS.has(key_id):
		_refresh_state()


func _on_player_changed(_player: Player) -> void:
	_bind_inventory(GameManager.inventory)
	_refresh_state()


func _bind_inventory(inventory: Inventory) -> void:
	if _inventory == inventory:
		return
	if is_instance_valid(_inventory):
		_inventory.changed.disconnect(_refresh_state)
	_inventory = inventory
	if _inventory != null:
		_inventory.changed.connect(_refresh_state)


func _on_interaction_requested(interactor: Player, key_id: StringName) -> void:
	if GameManager.has_stone_table_key(key_id):
		return
	var inventory := interactor.get_node_or_null("Inventory") as Inventory
	if inventory == null or not inventory.has_item(key_id):
		return
	if inventory.remove_item(key_id, 1) != 1:
		return
	if not GameManager.set_stone_table_key(key_id, true):
		inventory.add_item(KEY_ITEMS[key_id] as BaseItem, 1)


func _on_debug_toggled(placed: bool, key_id: StringName) -> void:
	GameManager.set_stone_table_key(key_id, placed)


func _on_debug_inventory_toggled(carried: bool, key_id: StringName) -> void:
	if _inventory == null:
		_refresh_state()
		return
	if carried:
		if _inventory.add_item(KEY_ITEMS[key_id] as BaseItem, 1) != 0:
			push_warning("Stone Table debug: Inventory is full; cannot add %s" % key_id)
	else:
		_inventory.remove_item(key_id, _inventory.count_item(key_id))
	_refresh_state()
