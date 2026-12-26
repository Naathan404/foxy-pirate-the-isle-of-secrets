extends Node3D
## Places carried keys and shows their persistent state on the table.

const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")
const PLACEMENT_VFX = preload("res://world/biomes/hub/objects/stone_table_placement_vfx.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const DIALOGUE_LAYOUT_WARMUP := preload("res://gameplay/ui/dialogue_layout_warmup.gd")
const DIALOGUE_DIR := "res://dialog/world/stone_table/"
const DIALOGUE_LAYOUT_KEEP_HIDDEN := 1
const KEY_IDS: Array[StringName] = [&"key_ember", &"key_tide", &"key_flora", &"key_gale"]
const KEY_PROMPTS := ["Place Ember Key", "Place Tide Key", "Place Flora Key", "Place Gale Key"]
const KEY_LABELS := ["Ember / Lava", "Tide / Sea", "Flora / Swamp", "Gale / Ice"]
const PLACEMENT_VFX_LAYER := 40
const SOCKET_SURFACE_OFFSET := 0.05
const RING_APPEAR_SCALE := 0.65
const RING_OVERSHOOT_SCALE := 1.12
const RING_GROW_SECONDS := 0.36
const RING_SETTLE_SECONDS := 0.5
const SURFACE_START_TRANSPARENCY := 0.4
const SURFACE_REVEAL_SECONDS := 0.7
const WARMUP_KEY := "stone_table"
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
var _debug_inventory_checks: Dictionary[StringName, CheckBox] = {}
var _inventory: Inventory
var _placing_key: StringName = &""
var _presentation_active := false
var _dialogue_player: Player
var _dialogue_player_was_blocked := false
var _next_inspection: Dictionary[StringName, int] = {}

@onready var _art: MeshInstance3D = $Art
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
	DIALOGUE_LAYOUT_WARMUP.prepare.call_deferred(get_node_or_null("/root/Dialogic"))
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


func get_warmup_key() -> String:
	return WARMUP_KEY


## The rings and glows of a placed key, hidden until then, so the loading screen draws them first.
func get_warmup_visuals() -> Array[Node]:
	var visuals: Array[Node] = []
	for index: int in KEY_IDS.size():
		for source: Node3D in [_rings[index], _veins[index], _surface_glows[index]]:
			var copy := source.duplicate(0) as Node3D
			copy.position = Vector3.ZERO
			visuals.append(copy)
	return visuals


func _refresh_state() -> void:
	for index: int in KEY_IDS.size():
		var key_id := KEY_IDS[index]
		var placed := GameManager.has_stone_table_key(key_id)
		var showing := placed and key_id != _placing_key
		_rings[index].visible = showing
		_veins[index].visible = showing
		_surface_glows[index].visible = showing
		var carried := _inventory != null and _inventory.has_item(key_id)
		if _presentation_active:
			_interactions[index].hide_prompt_immediately()
		else:
			var prompt: String = KEY_PROMPTS[index] if carried and not placed else "Inspect"
			_interactions[index].set_prompt_text(prompt)
			_interactions[index].set_interaction_enabled(true)
		if _debug_inventory_checks.has(key_id):
			_debug_inventory_checks[key_id].set_pressed_no_signal(carried)


func _mount_debug_controls() -> void:
	var controls := VBoxContainer.new()
	add_child(controls)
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
	if _presentation_active:
		return
	# The first use of the table is Pico's: he explains the seal in place of Foxy's own remark.
	# A key Foxy carries is placed once he is done.
	var encounters: Node = GameManager.pico_coral_encounter
	var inventory := interactor.get_node_or_null("Inventory") as Inventory
	var carries_key := inventory != null and inventory.has_item(key_id)
	if not GameManager.has_stone_table_key(key_id) and encounters.wants_seal_talk():
		var then := (
			_on_interaction_requested.bind(interactor, key_id) if carries_key else Callable()
		)
		if encounters.queue_seal_talk(then):
			return
	if GameManager.has_stone_table_key(key_id):
		_start_inspection(interactor, key_id, true)
		return
	if inventory == null or not inventory.has_item(key_id):
		_start_inspection(interactor, key_id, false)
		return
	_placing_key = key_id
	_presentation_active = true
	if inventory.remove_item(key_id, 1) != 1:
		_placing_key = &""
		_presentation_active = false
		_refresh_state()
		return
	if not GameManager.set_stone_table_key(key_id, true):
		inventory.add_item(KEY_ITEMS[key_id] as BaseItem, 1)
		_placing_key = &""
		_presentation_active = false
		_refresh_state()
		return
	_play_placement(interactor, key_id)


func _start_inspection(interactor: Player, key_id: StringName, placed: bool) -> void:
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic == null or dialogic.get("current_timeline") != null:
		return
	var suffix := "placed"
	if not placed:
		var variant: int = _next_inspection.get(key_id, 0)
		suffix = "mystery" if variant == 0 else "tip"
	var timeline := DIALOGUE_DIR + String(key_id).trim_prefix("key_") + "_" + suffix + ".dtl"
	if not ResourceLoader.exists(timeline):
		push_warning("Stone Table: dialogue timeline not found: %s" % timeline)
		return
	if not placed:
		_next_inspection[key_id] = 1 - _next_inspection.get(key_id, 0)
	_dialogue_player = interactor
	_dialogue_player_was_blocked = interactor.blocked
	_presentation_active = true
	interactor.blocked = true
	interactor.hold_for_dialogue()
	_refresh_state()
	ProjectSettings.set_setting("dialogic/layout/default_style", UI_STYLES.DIALOGUE_STYLE_PATH)
	ProjectSettings.set_setting("dialogic/layout/end_behaviour", DIALOGUE_LAYOUT_KEEP_HIDDEN)
	var styles: Node = dialogic.call(&"get_subsystem", "Styles")
	if is_instance_valid(styles):
		styles.call(&"change_style", UI_STYLES.DIALOGUE_STYLE_PATH)
	dialogic.connect(&"timeline_ended", _on_inspection_finished, CONNECT_ONE_SHOT)
	dialogic.call(&"start", timeline)


func _on_inspection_finished() -> void:
	if is_instance_valid(_dialogue_player):
		_dialogue_player.blocked = _dialogue_player_was_blocked
	_dialogue_player = null
	_presentation_active = false
	_refresh_state()


func _exit_tree() -> void:
	if _dialogue_player == null:
		return
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.is_connected(&"timeline_ended", _on_inspection_finished):
		dialogic.disconnect(&"timeline_ended", _on_inspection_finished)
		dialogic.call(&"end_timeline")
	if is_instance_valid(_dialogue_player):
		_dialogue_player.blocked = _dialogue_player_was_blocked
	_dialogue_player = null


func _play_placement(interactor: Player, key_id: StringName) -> void:
	var index := KEY_IDS.find(key_id)
	var ring := _rings[index]
	var target := to_global(
		Vector3(ring.position.x, _art.position.y + SOCKET_SURFACE_OFFSET, ring.position.z)
	)
	var material := _veins[index].material_override as ShaderMaterial
	var accent: Color = material.get_shader_parameter("light_tint")
	var item := KEY_ITEMS[key_id] as BaseItem
	var layer := CanvasLayer.new()
	layer.layer = PLACEMENT_VFX_LAYER
	add_child(layer)
	var effect := PLACEMENT_VFX.new() as Control
	layer.add_child(effect)
	effect.impact_reached.connect(_on_placement_impact.bind(key_id))
	effect.finished.connect(_on_placement_finished)
	if not effect.begin(interactor, target, item.icon, accent):
		layer.queue_free()
		_on_placement_impact(key_id)
		_on_placement_finished()


func _on_placement_impact(key_id: StringName) -> void:
	if _placing_key != key_id:
		return
	_placing_key = &""
	_refresh_state()
	var index := KEY_IDS.find(key_id)
	var ring := _rings[index]
	ring.scale = Vector3.ONE * RING_APPEAR_SCALE
	var reveal := create_tween()
	reveal.set_parallel(true)
	reveal.tween_property(ring, "scale", Vector3.ONE * RING_OVERSHOOT_SCALE, RING_GROW_SECONDS)
	_surface_glows[index].transparency = SURFACE_START_TRANSPARENCY
	reveal.tween_property(_surface_glows[index], "transparency", 0.0, SURFACE_REVEAL_SECONDS)
	reveal.chain().tween_property(ring, "scale", Vector3.ONE, RING_SETTLE_SECONDS)


func _on_placement_finished() -> void:
	_presentation_active = false
	_refresh_state()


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
