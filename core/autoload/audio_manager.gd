extends Node
## Shared one-shot voices and scene soundscape.

enum MenuCue {
	FOCUS, CONFIRM, BACK, ERROR, QUEST_COMPLETE, SHOP_OPEN, SHOP_CLOSE,
	WHEEL_OPEN, WHEEL_CLOSE, WHEEL_TICK, BAG_TAB, BAG_SELECT,
}

const SOUNDSCAPE := preload("res://core/autoload/scene_soundscape.gd")
const BOSS_MUSIC := SOUNDSCAPE.BossMusic
const MENU_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/ui/menu_focus.wav"),
	preload("res://assets/audio/ui/menu_confirm.wav"),
	preload("res://assets/audio/ui/menu_back.wav"),
	preload("res://assets/audio/ui/menu_error.wav"),
	preload("res://assets/audio/ui/quest_complete.wav"),
	preload("res://assets/audio/ui/shop_open.wav"),
	preload("res://assets/audio/ui/shop_close.wav"),
	preload("res://assets/audio/ui/wheel_open.wav"),
	preload("res://assets/audio/ui/wheel_close.wav"),
	preload("res://assets/audio/ui/wheel_tick.wav"),
	preload("res://assets/audio/ui/bag_tab.wav"),
	preload("res://assets/audio/ui/bag_select.wav"),
]
const MENU_VOLUME_DB: Array[float] = [
	-18.0, -13.0, -15.0, -11.0, -11.0, -13.0, -15.0,
	-17.0, -19.0, -20.0, -14.0, -19.0,
]
const MENU_FOCUS_INTERVAL_MSEC := 85
const COIN_PICKUP_SOUND := preload("res://assets/audio/foley/coin_pickup.wav")
const COIN_PICKUP_VOLUME_DB := -13.0
const COIN_PICKUP_INTERVAL_MSEC := 160
const ITEM_PICKUP_SOUND := preload("res://assets/audio/foley/item_pickup.wav")
const ITEM_PICKUP_VOLUME_DB := -18.0
const ITEM_PICKUP_INTERVAL_MSEC := 100
const DIALOGUE_VOLUME_DB := -15.0
const PICO_VOLUME_DB := -16.0
const PICO_INTERVAL_MSEC := 650
const DIALOGUE_SOUNDS: Dictionary[StringName, Array] = {
	&"pico":
	[
		preload("res://assets/audio/dialogue/pico_1.wav"),
		preload("res://assets/audio/dialogue/pico_2.wav"),
	],
	&"silas":
	[
		preload("res://assets/audio/dialogue/silas_1.wav"),
		preload("res://assets/audio/dialogue/silas_2.wav"),
	],
	&"master_tortuga": [preload("res://assets/audio/dialogue/tortuga.wav")],
	&"mushroom": [preload("res://assets/audio/dialogue/mushroom.wav")],
	&"blubberbeard": [preload("res://assets/audio/dialogue/blubberbeard.wav")],
}

@export_range(1, 64, 1) var sfx_voice_count: int = 12
@export_range(1, 64, 1) var spatial_voice_count: int = 16
@export_range(1, 16, 1) var ui_voice_count: int = 4
## The gameplay camera sits about 28 units above/behind Foxy
@export var spatial_unit_size: float = 32.0
@export var spatial_max_distance: float = 80.0

var _sfx_pool: Array[AudioStreamPlayer] = []
var _spatial_pool: Array[AudioStreamPlayer3D] = []
var _ui_pool: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _next_spatial: int = 0
var _next_ui: int = 0
var _soundscape := SOUNDSCAPE.new()
var _next_focus_sound_msec: int = 0
var _next_coin_pickup_msec: int = 0
var _next_item_pickup_msec: int = 0
var _speech := AudioStreamPlayer.new()
var _speech_owner: Node
var _last_speech_take: AudioStream
var _next_pico_sound_msec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_flat_pool(_sfx_pool, maxi(1, sfx_voice_count), &"SFX", Node.PROCESS_MODE_PAUSABLE)
	_create_flat_pool(_ui_pool, maxi(1, ui_voice_count), &"UI", Node.PROCESS_MODE_ALWAYS)
	for index in maxi(1, spatial_voice_count):
		var voice := AudioStreamPlayer3D.new()
		voice.name = "SpatialSFX%d" % index
		voice.bus = &"SFX"
		voice.process_mode = Node.PROCESS_MODE_PAUSABLE
		voice.unit_size = maxf(0.01, spatial_unit_size)
		voice.max_distance = maxf(0.0, spatial_max_distance)
		voice.finished.connect(_release_voice.bind(voice))
		add_child(voice)
		_spatial_pool.append(voice)
	_soundscape.name = "SceneSoundscape"
	add_child(_soundscape)
	_speech.name = "DialogueSpeech"
	_speech.bus = &"UI"
	_speech.volume_db = DIALOGUE_VOLUME_DB
	_speech.finished.connect(_clear_dialogue_cue)
	add_child(_speech)
	_connect_dialogic.call_deferred()


func play_sfx(
	stream: AudioStream, volume_db: float = 0.0, pitch_scale: float = 1.0
) -> AudioStreamPlayer:
	if stream == null or get_tree().paused:
		return null
	var index := _find_voice(_sfx_pool, _next_sfx)
	_next_sfx = (index + 1) % _sfx_pool.size()
	var voice := _sfx_pool[index]
	voice.stop()
	voice.stream = stream
	voice.volume_db = clampf(volume_db, -80.0, 6.0)
	voice.pitch_scale = clampf(pitch_scale, 0.01, 4.0)
	voice.play()
	return voice


func play_sfx_3d(
	stream: AudioStream, at: Vector3, volume_db: float = 0.0, pitch_scale: float = 1.0
) -> AudioStreamPlayer3D:
	if stream == null or get_tree().paused:
		return null
	var index := _find_voice(_spatial_pool, _next_spatial)
	_next_spatial = (index + 1) % _spatial_pool.size()
	var voice := _spatial_pool[index]
	voice.stop()
	voice.stream = stream
	voice.global_position = at
	voice.volume_db = clampf(volume_db, -80.0, 6.0)
	voice.pitch_scale = clampf(pitch_scale, 0.01, 4.0)
	voice.play()
	return voice


func play_ui(
	stream: AudioStream, volume_db: float = 0.0, pitch_scale: float = 1.0
) -> AudioStreamPlayer:
	if stream == null:
		return null
	var index := _find_voice(_ui_pool, _next_ui)
	_next_ui = (index + 1) % _ui_pool.size()
	var voice := _ui_pool[index]
	voice.stop()
	voice.stream = stream
	voice.volume_db = clampf(volume_db, -80.0, 6.0)
	voice.pitch_scale = clampf(pitch_scale, 0.01, 4.0)
	voice.play()
	return voice


func stop_all_sfx() -> void:
	for pool in [_sfx_pool, _spatial_pool, _ui_pool]:
		for voice in pool:
			voice.stop()
			voice.stream = null
	_next_sfx = 0
	_next_spatial = 0
	_next_ui = 0
	_next_coin_pickup_msec = 0
	_next_item_pickup_msec = 0
	_clear_dialogue_cue()


func play_menu_cue(cue: MenuCue) -> void:
	if cue == MenuCue.FOCUS:
		var now := Time.get_ticks_msec()
		if now < _next_focus_sound_msec:
			return
		_next_focus_sound_msec = now + MENU_FOCUS_INTERVAL_MSEC
	play_ui(MENU_SOUNDS[cue], MENU_VOLUME_DB[cue])


func play_coin_pickup() -> void:
	var now := Time.get_ticks_msec()
	if get_tree().paused or now < _next_coin_pickup_msec:
		return
	# One chest can send a whole group of coins to Foxy in the same physics tick.
	_next_coin_pickup_msec = now + COIN_PICKUP_INTERVAL_MSEC
	play_sfx(COIN_PICKUP_SOUND, COIN_PICKUP_VOLUME_DB, randf_range(0.96, 1.06))


func play_item_pickup() -> void:
	var now := Time.get_ticks_msec()
	if get_tree().paused or now < _next_item_pickup_msec:
		return
	# Several material drops can reach Foxy together. Keep the cue from stacking.
	_next_item_pickup_msec = now + ITEM_PICKUP_INTERVAL_MSEC
	play_sfx(ITEM_PICKUP_SOUND, ITEM_PICKUP_VOLUME_DB, randf_range(0.96, 1.04))


func play_bag_selection() -> void:
	play_menu_cue(MenuCue.BAG_SELECT)


func bind_menu_focus(button: BaseButton) -> void:
	var play_focus := _play_button_focus.bind(button)
	button.focus_entered.connect(play_focus)
	button.mouse_entered.connect(play_focus)


## Disabled buttons still receive GUI mouse input but never emit pressed.
func bind_blocked_press(button: BaseButton) -> void:
	button.gui_input.connect(_play_blocked_press.bind(button))


func set_boss_music(room: Node, mode: SOUNDSCAPE.BossMusic) -> void:
	_soundscape.set_boss_music(room, mode)


func play_pico_line(source: Node) -> void:
	_play_dialogue_cue(&"pico", source, false)


func play_pico_reminder(source: Node) -> void:
	_play_dialogue_cue(&"pico", source)


func stop_dialogue_cue(source: Node) -> void:
	if _speech_owner == source:
		_clear_dialogue_cue()


func _connect_dialogic() -> void:
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic == null or not dialogic.has_subsystem("Text"):
		return
	dialogic.Text.text_started.connect(_on_dialogic_line.bind(dialogic))
	dialogic.timeline_ended.connect(stop_dialogue_cue.bind(dialogic))


func _on_dialogic_line(info: Dictionary, source: Node) -> void:
	var speaker := info.get("character") as DialogicCharacter
	var line := String(info.get("text", "")).strip_edges()
	if speaker == null or line.is_empty():
		stop_dialogue_cue(source)
		return
	# Some existing timelines use a display name and Dialogic creates a runtime character.
	var identifier := speaker.get_identifier()
	if identifier.is_empty():
		identifier = speaker.display_name
	_play_dialogue_cue(StringName(identifier.to_lower().replace(" ", "_")), source)


func _play_dialogue_cue(speaker_id: StringName, source: Node, throttle_pico: bool = true) -> void:
	var takes: Array = DIALOGUE_SOUNDS.get(speaker_id, [])
	if takes.is_empty():
		stop_dialogue_cue(source)
		return
	var is_pico := speaker_id == &"pico"
	if is_pico:
		var now := Time.get_ticks_msec()
		if throttle_pico and now < _next_pico_sound_msec:
			return
		_next_pico_sound_msec = now + PICO_INTERVAL_MSEC
	var take := takes.pick_random() as AudioStream
	if takes.size() > 1 and take == _last_speech_take:
		take = takes[(takes.find(take) + 1) % takes.size()]
	_last_speech_take = take
	_speech.stop()
	_speech_owner = source
	_speech.stream = take
	_speech.volume_db = PICO_VOLUME_DB if is_pico else DIALOGUE_VOLUME_DB
	_speech.pitch_scale = randf_range(0.89, 0.96) if is_pico else randf_range(0.96, 1.04)
	_speech.play()


func _clear_dialogue_cue() -> void:
	_speech.stop()
	_speech.stream = null
	_speech_owner = null


func _find_voice(pool: Array, cursor: int) -> int:
	# Prefer a free voice. When full, replace one in round-robin order.
	for offset in pool.size():
		var index := (cursor + offset) % pool.size()
		if not pool[index].playing:
			return index
	return cursor


func _create_flat_pool(
	pool: Array[AudioStreamPlayer], count: int, bus: StringName, mode: ProcessMode
) -> void:
	for index in count:
		var voice := AudioStreamPlayer.new()
		voice.name = "%s%d" % [bus, index]
		voice.bus = bus
		voice.process_mode = mode
		voice.finished.connect(_release_voice.bind(voice))
		add_child(voice)
		pool.append(voice)


func _release_voice(voice: Node) -> void:
	# Finished voices stay in the pool but release their stream reference.
	voice.set(&"stream", null)


func _play_button_focus(button: BaseButton) -> void:
	if not button.disabled and button.is_visible_in_tree():
		play_menu_cue(MenuCue.FOCUS)


func _play_blocked_press(event: InputEvent, button: BaseButton) -> void:
	if not button.disabled or not event is InputEventMouseButton:
		return
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		play_menu_cue(MenuCue.ERROR)
