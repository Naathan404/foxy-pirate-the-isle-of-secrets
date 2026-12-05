extends Node
## Keeps the same bed playing across rooms and crossfades when the scene's audio changes.

const MENU_SCENE := "res://ui/main_menu/main_menu.tscn"
const CORAL_DIRECTORY := "res://world/biomes/coral_valley/map/"
const SWAMP_DIRECTORY := "res://world/biomes/swamp/map/"
const LAVA_DIRECTORY := "res://world/biomes/lava/map/"
const ICE_DIRECTORY := "res://world/biomes/ice/map/"
const HUB_DIRECTORY := "res://world/biomes/hub/map/"
const TUTORIAL_DIRECTORY := "res://world/biomes/tutorial/"
const MENU_MUSIC: AudioStream = preload("res://assets/audio/music/title_menu.ogg")
const CORAL_MUSIC: AudioStream = preload("res://assets/audio/music/coral_valley.ogg")
const SWAMP_MUSIC: AudioStream = preload("res://assets/audio/music/misty_swamp.ogg")
const LAVA_MUSIC: AudioStream = preload("res://assets/audio/music/smithy_mountain.ogg")
const ICE_MUSIC: AudioStream = preload("res://assets/audio/music/frostwind_graveyard.ogg")
const TUTORIAL_MUSIC: AudioStream = preload("res://assets/audio/music/wreckwake_shore.ogg")
const BOSS_MUSIC: AudioStream = preload("res://assets/audio/music/blubberbeard.ogg")
const HUB_MUSIC: AudioStream = preload("res://assets/audio/music/castaway_cove.ogg")
const CORAL_AMBIENCE: AudioStream = preload("res://assets/audio/ambience/coral_valley.ogg")
const SWAMP_AMBIENCE: AudioStream = preload("res://assets/audio/ambience/misty_swamp.ogg")
const HUB_AMBIENCE: AudioStream = preload("res://assets/audio/ambience/castaway_wind.ogg")
const FADE_SECONDS := 0.85
const MUSIC_GAIN := 0.23
const AMBIENCE_GAIN := 0.20

var _music: Array[AudioStreamPlayer] = []
var _ambience: Array[AudioStreamPlayer] = []
var _crossfade: Tween
var _boss_music_active := false


func _ready() -> void:
	for index in 2:
		_music.append(_make_player("Music%d" % index, &"Music"))
		_ambience.append(_make_player("Ambience%d" % index, &"Ambience"))
	get_tree().scene_changed.connect(_on_scene_changed)
	_on_scene_changed.call_deferred()


func set_boss_music(room: Node, active: bool) -> void:
	if room != get_tree().current_scene:
		return
	_boss_music_active = active
	_sync_tracks(room.scene_file_path)


func _on_scene_changed() -> void:
	var scene := get_tree().current_scene
	_boss_music_active = false
	_sync_tracks(scene.scene_file_path if scene != null else "")


func _sync_tracks(path: String) -> void:
	var music: AudioStream
	var ambience: AudioStream
	if path == MENU_SCENE:
		music = MENU_MUSIC
	elif path.begins_with(CORAL_DIRECTORY):
		music = BOSS_MUSIC if _boss_music_active else CORAL_MUSIC
		ambience = CORAL_AMBIENCE
	elif path.begins_with(SWAMP_DIRECTORY):
		music = SWAMP_MUSIC
		ambience = SWAMP_AMBIENCE
	elif path.begins_with(LAVA_DIRECTORY):
		music = LAVA_MUSIC
	elif path.begins_with(ICE_DIRECTORY):
		music = ICE_MUSIC
	elif path.begins_with(HUB_DIRECTORY):
		music = HUB_MUSIC
		ambience = HUB_AMBIENCE
	elif path.begins_with(TUTORIAL_DIRECTORY):
		music = TUTORIAL_MUSIC
	if _music[0].stream == music and _ambience[0].stream == ambience:
		return
	if _crossfade != null and _crossfade.is_valid():
		_crossfade.kill()
	_crossfade = create_tween().set_parallel().set_ignore_time_scale(true)
	_crossfade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_set_track(_music, music, MUSIC_GAIN)
	_set_track(_ambience, ambience, AMBIENCE_GAIN)


func _make_player(player_name: String, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus
	player.volume_linear = 0.0
	add_child(player)
	return player


func _set_track(players: Array[AudioStreamPlayer], stream: AudioStream, gain: float) -> void:
	if players[0].stream != stream:
		players.reverse()
		var incoming := players[0]
		if incoming.stream != stream:
			incoming.stop()
			incoming.stream = stream
			incoming.volume_linear = 0.0
			if stream != null:
				incoming.play()
	if stream != null:
		_crossfade.tween_property(players[0], "volume_linear", gain, FADE_SECONDS)
	var outgoing := players[1]
	if outgoing.playing:
		_crossfade.tween_property(outgoing, "volume_linear", 0.0, FADE_SECONDS)
		_crossfade.tween_callback(_stop_track.bind(outgoing)).set_delay(FADE_SECONDS)


func _stop_track(player: AudioStreamPlayer) -> void:
	player.stop()
	player.stream = null
