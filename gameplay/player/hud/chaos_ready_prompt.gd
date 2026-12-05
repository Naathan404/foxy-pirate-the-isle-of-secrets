class_name ChaosReadyPrompt
extends PanelContainer
## A full-Chaos key hint beside the skill arc; its animation never moves the HUD layout.

## Whether the weapon skill can be offered to the player right now.
signal readiness_changed(is_ready: bool)

const DEFAULT_ACTION := &"secondary_attack"
const PUNCH_SECONDS := 0.42
const PUNCH_SCALE := 1.18
const PULSE_SECONDS := 1.05
const PULSE_SCALE := 1.08
const MIN_ALPHA := 0.55
const KEY_FONT_SIZE := 24
const KEY_MIN_FONT_SIZE := 14
const KEY_WIDTH_PIXELS := 62.0

var _chaos: ChaosComponent
var _weapons: WeaponController
var _player: Player
var _full := false
var _showing := false
var _elapsed := 0.0

@onready var _key: Label = $Key
@onready var _mouse_icon: TextureRect = $MouseIcon


func _ready() -> void:
	hide()
	set_process(false)
	resized.connect(_update_pivot)
	get_node("/root/GameSettings").bindings_changed.connect(_refresh_key)
	_update_pivot()


func _process(delta: float) -> void:
	_sync_visibility()
	if not _showing:
		return
	_elapsed += maxf(0.0, delta)
	if _elapsed < PUNCH_SECONDS:
		scale = Vector2.ONE * (1.0 + sin(_elapsed / PUNCH_SECONDS * PI) * (PUNCH_SCALE - 1.0))
		modulate.a = 1.0
	else:
		var wave := 0.5 + 0.5 * cos((_elapsed - PUNCH_SECONDS) * TAU / PULSE_SECONDS)
		scale = Vector2.ONE * lerpf(1.0, PULSE_SCALE, wave)
		modulate.a = lerpf(MIN_ALPHA, 1.0, wave)


func bind_components(chaos: ChaosComponent, weapons: WeaponController, player: Player) -> void:
	_chaos = chaos
	_weapons = weapons
	_player = player
	if is_instance_valid(_chaos):
		_chaos.chaos_changed.connect(set_stat)
		set_stat(_chaos.current, _chaos.maximum)
	if is_instance_valid(_weapons):
		_weapons.weapon_changed.connect(_on_weapon_changed)
	_refresh_key()


func set_stat(current: float, maximum: float) -> void:
	_full = maximum > 0.0 and current >= maximum
	# Keep the full-Chaos reminder stable through attacks, aiming and cooldowns.
	set_process(_full)
	_sync_visibility()


func _sync_visibility() -> void:
	var ready := _full and is_instance_valid(_weapons) and _weapons.equipped != null
	if ready:
		ready = _weapons.equipped.get_attack(&"secondary") != null
	if is_instance_valid(_player):
		ready = ready and not _player.dead
	ready = ready and (get_parent() as CanvasItem).is_visible_in_tree()
	if ready == _showing:
		return
	_showing = ready
	visible = ready
	readiness_changed.emit(ready)
	_elapsed = 0.0
	scale = Vector2.ONE
	modulate.a = 1.0
	if ready:
		_refresh_key()
		_update_pivot()


func _refresh_key() -> void:
	var action := _player.secondary_attack_action if is_instance_valid(_player) else DEFAULT_ACTION
	_key.text = InventoryMenuFormat.action_key(action)
	_mouse_icon.visible = _key.text == "RMB"
	_key.visible = not _mouse_icon.visible
	var font := _key.get_theme_font(&"font")
	var width := font.get_string_size(_key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FONT_SIZE).x
	var font_size := clampi(
		floori(KEY_FONT_SIZE * KEY_WIDTH_PIXELS / maxf(KEY_WIDTH_PIXELS, width)),
		KEY_MIN_FONT_SIZE,
		KEY_FONT_SIZE
	)
	_key.add_theme_font_size_override(&"font_size", font_size)


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _on_weapon_changed(_weapon: WeaponInstance) -> void:
	_sync_visibility()
