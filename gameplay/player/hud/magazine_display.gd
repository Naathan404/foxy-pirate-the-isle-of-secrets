class_name MagazineDisplay
extends Control
## HUD for magazine weapons such as the Shotgun. A row of slots shows chambered rounds in
## colour and fired ones in grey: firing flicks a shell out, reloading drops shells back in
## one by one under a filling powder bar, and a small ring above Foxy mirrors the reload where
## the player is looking. Shells are only ever scaled uniformly, never stretched to a slot.
## Shown only while the equipped weapon's normal attack has a magazine.

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const INSERT_SOUND: AudioStream = preload("res://assets/audio/combat/shotgun_shell_insert.wav")
const INK := Color(0.16, 0.06, 0.08, 0.95)
const CREAM := Color(1.0, 0.89, 0.61)
const POWDER := Color(1.0, 0.62, 0.2)
const DANGER := Color(1.0, 0.3, 0.24)
const SLOT_FILL := Color(0.2, 0.1, 0.1, 0.78)
const SLOT_BORDER := Color(0.47, 0.3, 0.25, 0.95)
const SPENT_TINT := Color(0.8, 0.8, 0.8, 0.85)
const EJECT_SECONDS := 0.45
const INSERT_FLASH_SECONDS := 0.25
const READY_FLASH_SECONDS := 0.35
const SHAKE_SECONDS := 0.28
const REJECT_SOUND_COOLDOWN_SECONDS := 0.35

@export_group("Layout")
@export var slot_size := Vector2(32.0, 38.0)
## Empty border kept between a shell and the edge of its slot.
@export_range(0.0, 10.0, 0.5) var slot_padding: float = 2.0
@export_range(0.0, 20.0, 0.5) var shell_gap: float = 4.0
@export_range(2.0, 16.0, 0.5) var bar_height: float = 6.0
@export_range(0.0, 20.0, 0.5) var bar_gap: float = 5.0
@export_range(8, 40, 1) var label_font_size: int = 17

@export_group("Art")
@export var shell_texture: Texture2D = UI_ICONS.SHOTGUN_SHELL_LOADED
## The same shell drawn grey, shown in every slot whose round has been fired.
@export var spent_shell_texture: Texture2D = UI_ICONS.SHOTGUN_SHELL_SPENT

@export_group("Reload Ring")
## Ring drawn above Foxy while reloading; 0 radius hides it.
@export_range(0.0, 60.0, 0.5) var ring_radius: float = 15.0
@export_range(1.0, 10.0, 0.5) var ring_width: float = 4.0
@export var ring_head_offset := Vector3(0.0, 2.35, 0.0)

@export_group("Audio")
@export var insert_sound: AudioStream = INSERT_SOUND
@export var ready_sound: AudioStream = preload("res://assets/audio/combat/shotgun_pump.wav")
@export var dry_sound: AudioStream = preload("res://assets/audio/combat/shotgun_dry.wav")
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var reload_volume_db: float = -5.0

var weapon_controller: WeaponController
var ammo: AmmoComponent

var _player: Player
var _capacity := 0
var _loaded := 0
var _reserve := 0
var _reloading := false
var _reload_progress := 0.0
var _shown_while_reloading := 0
## Rounds at the last magazine event; inventory changes arrive before the shot's event.
var _last_chambered := 0
var _ejects: Array[Dictionary] = []
var _insert_flash: Dictionary[int, float] = {}
var _ready_flash := 0.0
var _shake := 0.0
var _reject_cooldown := 0.0
var _ring: Control
var _slot_style := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot_style.set_corner_radius_all(7)
	_slot_style.set_border_width_all(2)
	_slot_style.bg_color = SLOT_FILL
	_slot_style.shadow_color = INK
	_slot_style.shadow_size = 2
	_ring = Control.new()
	_ring.name = "ReloadRing"
	_ring.top_level = true
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	hide()


## Player HUD wires the components after its own ready; safe to call once.
func setup(controller: WeaponController, ammo_component: AmmoComponent, player: Player) -> void:
	weapon_controller = controller
	ammo = ammo_component
	_player = player
	if is_instance_valid(weapon_controller):
		weapon_controller.weapon_changed.connect(_on_weapon_changed)
		weapon_controller.magazine.rounds_changed.connect(_on_magazine_changed)
		weapon_controller.magazine.reload_started.connect(_on_reload_started)
		weapon_controller.magazine.reload_finished.connect(_on_reload_finished)
	if is_instance_valid(ammo) and is_instance_valid(ammo.inventory):
		ammo.inventory.changed.connect(_sync)
	elif is_instance_valid(ammo):
		ammo.ammo_changed.connect(_on_ammo_changed)
	if is_instance_valid(_player):
		_player.action_rejected.connect(_on_action_rejected)
	_on_weapon_changed.call_deferred(null)


func _process(delta: float) -> void:
	if not visible:
		return
	_reject_cooldown = maxf(0.0, _reject_cooldown - delta)
	_shake = maxf(0.0, _shake - delta)
	_ready_flash = maxf(0.0, _ready_flash - delta)
	for slot: int in _insert_flash.keys():
		_insert_flash[slot] -= delta
		if _insert_flash[slot] <= 0.0:
			_insert_flash.erase(slot)
	for index in range(_ejects.size() - 1, -1, -1):
		_ejects[index][&"age"] = float(_ejects[index][&"age"]) + delta
		if float(_ejects[index][&"age"]) >= EJECT_SECONDS:
			_ejects.remove_at(index)
	if _reloading and is_instance_valid(weapon_controller):
		_reload_progress = weapon_controller.magazine.get_reload_progress(
			weapon_controller.equipped
		)
		_animate_reload_inserts()
	queue_redraw()
	_update_ring()


func _on_ammo_changed(_item_id: StringName, _amount: int) -> void:
	_sync()


func _sync() -> void:
	if not is_instance_valid(weapon_controller):
		hide()
		_ring.hide()
		return
	var weapon := weapon_controller.equipped
	_capacity = weapon_controller.magazine.get_capacity(weapon)
	visible = _capacity > 0
	if not visible:
		_reloading = false
		_ring.hide()
		return
	_loaded = weapon_controller.magazine.get_loaded_rounds(weapon)
	_reloading = weapon_controller.magazine.is_reloading(weapon)
	_reload_progress = weapon_controller.magazine.get_reload_progress(weapon_controller.equipped)
	var attack := weapon.definition.normal_attack
	var total := ammo.get_amount(attack.ammo_id) if is_instance_valid(ammo) else 0
	_reserve = maxi(0, total - _loaded)
	custom_minimum_size = Vector2(_row_width(), slot_size.y + bar_gap + bar_height)
	size = custom_minimum_size


func _on_weapon_changed(_weapon: WeaponInstance) -> void:
	_ejects.clear()
	_insert_flash.clear()
	_sync()
	_last_chambered = _loaded


func _on_magazine_changed(weapon: WeaponInstance) -> void:
	if weapon != weapon_controller.equipped:
		return
	var previous := _last_chambered
	_sync()
	_last_chambered = _loaded
	# A drop in chambered rounds outside a reload is a shot: flick those shells out.
	if not _reloading and _loaded < previous:
		for slot in range(_loaded, previous):
			_ejects.append({&"slot": slot, &"age": 0.0, &"spin": randf_range(-1.0, 1.0)})


func _on_reload_started(weapon: WeaponInstance, _duration_seconds: float) -> void:
	if weapon != weapon_controller.equipped:
		return
	_sync()
	_shown_while_reloading = _loaded
	_last_chambered = _loaded


func _on_reload_finished(weapon: WeaponInstance) -> void:
	if weapon != weapon_controller.equipped:
		return
	_reloading = false
	_sync()
	_last_chambered = _loaded
	_ready_flash = READY_FLASH_SECONDS
	_play(ready_sound, reload_volume_db, 1.0)


## Shells slide in one at a time across the reload, each with its own click.
func _animate_reload_inserts() -> void:
	var target := mini(_capacity, _loaded + _reserve)
	var inserted := _loaded + floori(_reload_progress * float(target - _loaded) + 0.0001)
	inserted = mini(inserted, target - 1) if _reload_progress < 1.0 else target
	while _shown_while_reloading < inserted:
		_insert_flash[_shown_while_reloading] = INSERT_FLASH_SECONDS
		_shown_while_reloading += 1
		_play(insert_sound, reload_volume_db, randf_range(0.95, 1.08))


func _on_action_rejected(action: StringName) -> void:
	if action != &"normal_attack" or not visible or _player == null:
		return
	if _player.pending_attack_action != &"normal":
		return
	if not _reloading and _loaded > 0:
		return
	_shake = SHAKE_SECONDS
	if _reject_cooldown <= 0.0:
		_reject_cooldown = REJECT_SOUND_COOLDOWN_SECONDS
		_play(dry_sound, reload_volume_db, 1.0)


func _draw() -> void:
	if _capacity <= 0:
		return
	var shake_offset := Vector2.ZERO
	if _shake > 0.0:
		var strength := _shake / SHAKE_SECONDS
		shake_offset.x = sin(_shake * 70.0) * 4.0 * strength
	var empty := _loaded <= 0 and _reserve <= 0 and not _reloading
	var shown := _shown_while_reloading if _reloading else _loaded
	for slot in _capacity:
		_draw_shell(
			slot, Rect2(_slot_position(slot) + shake_offset, slot_size), slot < shown, empty
		)
	for eject: Dictionary in _ejects:
		_draw_eject(eject, shake_offset)
	_draw_reload_bar(shake_offset, empty)


## One slot: the shell in colour while chambered, grey once fired.
func _draw_shell(slot: int, rect: Rect2, chambered: bool, empty: bool) -> void:
	_draw_slot(rect, empty)
	var area := rect.grow(-slot_padding)
	var pop := 0.0
	if chambered and _insert_flash.has(slot):
		pop = _insert_flash[slot] / INSERT_FLASH_SECONDS
	if not chambered or pop > 0.0:
		draw_texture_rect(spent_shell_texture, _fit(spent_shell_texture, area), false, SPENT_TINT)
	if not chambered:
		return
	# Inserted shells drop in from above onto their grey outline.
	var shell_rect := _fit(shell_texture, area)
	shell_rect.position.y -= pop * pop * slot_size.y * 0.6
	var tint := Color.WHITE.lerp(Color(1.6, 1.4, 1.0), pop + _ready_flash / READY_FLASH_SECONDS)
	draw_texture_rect(shell_texture, shell_rect, false, tint)


func _draw_slot(rect: Rect2, empty: bool) -> void:
	var border := SLOT_BORDER
	if empty:
		border = DANGER.lerp(SLOT_BORDER, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
	elif _ready_flash > 0.0:
		border = SLOT_BORDER.lerp(CREAM, _ready_flash / READY_FLASH_SECONDS)
	_slot_style.border_color = border
	draw_style_box(_slot_style, rect)


## Largest rect with the texture's own proportions, centred inside `area`.
func _fit(texture: Texture2D, area: Rect2) -> Rect2:
	var source := texture.get_size()
	var fitted := source * minf(area.size.x / source.x, area.size.y / source.y)
	return Rect2(area.get_center() - fitted * 0.5, fitted)


func _draw_eject(eject: Dictionary, shake_offset: Vector2) -> void:
	var t := float(eject[&"age"]) / EJECT_SECONDS
	var area := Rect2(_slot_position(int(eject[&"slot"])) + shake_offset, slot_size)
	var shell_rect := _fit(shell_texture, area.grow(-slot_padding))
	# A short ballistic flick up and to the right, spinning and fading.
	var offset := Vector2(t * 30.0, -sin(t * PI) * 28.0 + t * t * 12.0)
	var angle := float(eject[&"spin"]) * t * 4.0 + t * 2.5
	draw_set_transform(shell_rect.get_center() + offset, angle)
	draw_texture_rect(
		shell_texture,
		Rect2(-shell_rect.size * 0.5, shell_rect.size),
		false,
		Color(1.0, 0.85, 0.75, 1.0 - t)
	)
	draw_set_transform(Vector2.ZERO)


func _draw_reload_bar(shake_offset: Vector2, empty: bool) -> void:
	var width := _row_width()
	var bar := Rect2(Vector2(0.0, slot_size.y + bar_gap) + shake_offset, Vector2(width, bar_height))
	draw_rect(bar.grow(1.5), INK)
	draw_rect(bar, Color(0.28, 0.16, 0.14, 0.9))
	var text := ""
	var text_color := CREAM
	if _reloading:
		var fill := bar
		fill.size.x *= _reload_progress
		draw_rect(fill, POWDER)
		draw_rect(
			Rect2(fill.position, Vector2(fill.size.x, bar_height * 0.4)), Color(1, 0.9, 0.6, 0.6)
		)
		text = TEXT.text("GAME_TEXT_0636")
	elif empty:
		text = TEXT.text("GAME_TEXT_0517")
		text_color = DANGER
	elif _ready_flash > 0.0:
		draw_rect(bar, Color(1.0, 0.86, 0.5, _ready_flash / READY_FLASH_SECONDS))
	if text.is_empty():
		return
	var at := bar.position + Vector2(0.0, bar_height + label_font_size * 0.95)
	var font_size := label_font_size - 3
	draw_string_outline(
		UI_FONTS.HANDWRITING, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 4, INK
	)
	draw_string(
		UI_FONTS.HANDWRITING, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, text_color
	)


func _row_width() -> float:
	return _capacity * slot_size.x + (_capacity - 1) * shell_gap


func _slot_position(slot: int) -> Vector2:
	return Vector2(slot * (slot_size.x + shell_gap), 0.0)


func _update_ring() -> void:
	var show_ring := visible and _reloading and ring_radius > 0.0 and is_instance_valid(_player)
	var camera := get_viewport().get_camera_3d()
	if not show_ring or not is_instance_valid(camera):
		_ring.hide()
		return
	var world := _player.global_position + ring_head_offset
	if camera.is_position_behind(world):
		_ring.hide()
		return
	# The ring is top level in the HUD layer; undo that layer's transform from screen space.
	var screen := camera.unproject_position(world)
	var canvas_position := get_canvas_transform().affine_inverse() * screen
	_ring.global_position = canvas_position - Vector2.ONE * (ring_radius + ring_width)
	_ring.size = Vector2.ONE * (ring_radius + ring_width) * 2.0
	_ring.show()
	_ring.queue_redraw()


func _draw_ring() -> void:
	var center := _ring.size * 0.5
	var start := -PI * 0.5
	_ring.draw_arc(center, ring_radius, 0.0, TAU, 40, INK, ring_width + 3.0, true)
	_ring.draw_arc(center, ring_radius, 0.0, TAU, 40, Color(0.3, 0.18, 0.16, 0.9), ring_width, true)
	_ring.draw_arc(
		center, ring_radius, start, start + TAU * _reload_progress, 40, POWDER, ring_width, true
	)
	var icon_area := Rect2(center, Vector2.ZERO).grow(ring_radius * 0.65)
	_ring.draw_texture_rect(shell_texture, _fit(shell_texture, icon_area), false)


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null and stream != null:
		audio.play_sfx(stream, volume_db, pitch)
