extends Node
## Crossfades regional music and ambience, with breaks between Coral Valley cues.

enum BossMusic { EXPLORATION, SILENCE, PHASE_ONE, PHASE_TWO, PHASE_THREE }

const MENU_SCENE := "res://ui/main_menu/main_menu.tscn"
const CORAL_DIRECTORY := "res://world/biomes/coral_valley/map/"
const SWAMP_DIRECTORY := "res://world/biomes/misty_swamp/map/"
const LAVA_DIRECTORY := "res://world/biomes/lava/map/"
const ICE_DIRECTORY := "res://world/biomes/ice/map/"
const HUB_DIRECTORY := "res://world/biomes/hub/map/"
const COVE_SCENE := HUB_DIRECTORY + "castaway_cove.tscn"
const TUTORIAL_DIRECTORY := "res://world/biomes/tutorial/"
const SILAS_MARKET_GROUP := &"silas_market_music"
const MENU_MUSIC: AudioStream = preload("res://assets/audio/music/title_menu.ogg")
const RAID_MUSIC := preload("res://assets/audio/music/coral_siege.ogg")
const SILAS_MARKET_MUSIC: AudioStream = preload("res://assets/audio/music/silas_black_market.ogg")
const CORAL_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/cay_breeze.ogg"),
	preload("res://assets/audio/music/treasure_hunter.ogg"),
	preload("res://assets/audio/music/saltwind_jig.ogg"),
	preload("res://assets/audio/music/coral_valley.ogg"),
	preload("res://assets/audio/music/coral_smugglers_run.ogg"),
	preload("res://assets/audio/music/coral_low_tide.ogg"),
]
const SWAMP_MUSIC: AudioStream = preload("res://assets/audio/music/misty_swamp.ogg")
const LAVA_MUSIC: AudioStream = preload("res://assets/audio/music/smithy_mountain.ogg")
const ICE_MUSIC: AudioStream = preload("res://assets/audio/music/frostwind_graveyard.ogg")
const TUTORIAL_MUSIC: AudioStream = preload("res://assets/audio/music/wreckwake_shore.ogg")
const BOSS_MUSIC: AudioStream = preload("res://assets/audio/music/blubberbeard.ogg")
const BOSS_STORM: AudioStream = preload("res://assets/audio/music/blubberbeard_storm.ogg")
const BOSS_TEMPEST: AudioStream = preload("res://assets/audio/music/blubberbeard_tempest.ogg")
const HUB_MUSIC: AudioStream = preload("res://assets/audio/music/castaway_cove.ogg")
const CORAL_AMBIENCE: AudioStream = preload("res://assets/audio/ambience/coral_valley.ogg")
const SWAMP_AMBIENCE: AudioStream = preload("res://assets/audio/ambience/misty_swamp.ogg")
const HUB_AMBIENCE: AudioStream = preload("res://assets/audio/ambience/castaway_wind.ogg")
const GULL_SOUND: AudioStream = preload("res://assets/audio/ambience/coastal_gulls.wav")
const CORAL_BOSS_TRACKS: Dictionary[BossMusic, AudioStream] = {
	BossMusic.PHASE_ONE: BOSS_MUSIC,
	BossMusic.PHASE_TWO: BOSS_STORM,
	BossMusic.PHASE_THREE: BOSS_TEMPEST,
}
## Seraphina borrows Blubberbeard's tracks until she has music of her own.
const SWAMP_BOSS_TRACKS: Dictionary[BossMusic, AudioStream] = {
	BossMusic.PHASE_ONE: BOSS_MUSIC,
	BossMusic.PHASE_TWO: BOSS_STORM,
	BossMusic.PHASE_THREE: BOSS_TEMPEST,
}
const FADE_SECONDS := 0.85
const BOSS_SILENCE_FADE_SECONDS := 0.35
const MUSIC_GAIN := 0.13
const BOSS_GAIN := 0.17
const TEMPEST_GAIN := 0.20
const AMBIENCE_GAIN := 0.20
const GULL_VOLUME_DB := -18.0
const GULL_MIN_INTERVAL_SECONDS := 45.0
const GULL_MAX_INTERVAL_SECONDS := 85.0
const CORAL_BREAK_MIN_SECONDS := 6.0
const CORAL_BREAK_MAX_SECONDS := 12.0

var _music: Array[AudioStreamPlayer] = []
var _ambience: Array[AudioStreamPlayer] = []
var _music_fade: Tween
var _ambience_fade: Tween
var _boss_music := BossMusic.EXPLORATION
var _active_raids: Dictionary[int, bool] = {}
var _is_coral := false
var _is_silas_market := false
var _coral_track: AudioStream
var _next_coral_index := 0
var _coral_break_seconds := 0.0
var _gull_player: AudioStreamPlayer
var _gulls_enabled := false
var _gull_seconds := 0.0


func _ready() -> void:
	for index in 2:
		var player := _make_player("Music%d" % index, &"Music")
		player.finished.connect(_on_music_finished.bind(player))
		_music.append(player)
		_ambience.append(_make_player("Ambience%d" % index, &"Ambience"))
	_gull_player = _make_player("CoastalGulls", &"Ambience")
	_gull_player.stream = GULL_SOUND
	_gull_player.volume_db = GULL_VOLUME_DB
	get_tree().scene_changed.connect(_on_scene_changed)
	_on_scene_changed.call_deferred()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if _gulls_enabled:
		_gull_seconds -= delta
		if _gull_seconds <= 0.0:
			_gull_player.pitch_scale = randf_range(0.96, 1.04)
			_gull_player.play()
			_gull_seconds = randf_range(GULL_MIN_INTERVAL_SECONDS, GULL_MAX_INTERVAL_SECONDS)
	if _is_silas_market or _coral_break_seconds <= 0.0 or not _active_raids.is_empty():
		return
	_coral_break_seconds -= delta
	if _coral_break_seconds <= 0.0 and _is_coral and _boss_music == BossMusic.EXPLORATION:
		_start_coral_track()
		_music_fade = _set_track(_music, _coral_track, MUSIC_GAIN, FADE_SECONDS, _music_fade)


func set_boss_music(room: Node, mode: BossMusic) -> void:
	if room == null or room != get_tree().current_scene or _boss_music == mode:
		return
	if _boss_tracks(room.scene_file_path).is_empty():
		return
	_boss_music = mode
	if _is_coral:
		_coral_track = null
		_coral_break_seconds = (
			randf_range(CORAL_BREAK_MIN_SECONDS, CORAL_BREAK_MAX_SECONDS)
			if mode == BossMusic.EXPLORATION
			else 0.0
		)
	_sync_tracks(room.scene_file_path)


func _on_scene_changed() -> void:
	var scene := get_tree().current_scene
	var path := scene.scene_file_path if scene != null else ""
	var entering_coral := path.begins_with(CORAL_DIRECTORY)
	if not entering_coral:
		_coral_track = null
		_next_coral_index = 0
		_coral_break_seconds = 0.0
	elif not _is_coral:
		_start_coral_track()
	elif _boss_music != BossMusic.EXPLORATION:
		_coral_break_seconds = randf_range(CORAL_BREAK_MIN_SECONDS, CORAL_BREAK_MAX_SECONDS)
	elif _coral_track == null and _coral_break_seconds <= 0.0:
		# The last raid may have exited while the next room was still loading.
		_start_coral_track()
	_active_raids.clear()
	if entering_coral:
		_watch_raids(scene)
	_is_coral = entering_coral
	_is_silas_market = scene != null and scene.is_in_group(SILAS_MARKET_GROUP)
	_boss_music = BossMusic.EXPLORATION
	_sync_tracks(path)


func _watch_raids(scene: Node) -> void:
	for stage: RaidStage in get_tree().get_nodes_in_group(RaidStage.MUSIC_GROUP):
		var id := stage.get_instance_id()
		var start := _on_raid_started.bind(id)
		if not scene.is_ancestor_of(stage) or stage.started.is_connected(start):
			continue
		stage.started.connect(start)
		stage.cleared.connect(_on_raid_ended.bind(id))
		stage.tree_exiting.connect(_on_raid_ended.bind(id))


func _on_raid_started(id: int) -> void:
	var scene := get_tree().current_scene
	if scene == null or not _is_coral:
		return
	_active_raids[id] = true
	_coral_break_seconds = 0.0
	_coral_track = null
	_sync_tracks(scene.scene_file_path)


func _on_raid_ended(id: int) -> void:
	if not _active_raids.erase(id) or not _active_raids.is_empty():
		return
	var scene := get_tree().current_scene
	if scene != null and _boss_music == BossMusic.EXPLORATION:
		_start_coral_track()
		_sync_tracks(scene.scene_file_path)


func _sync_tracks(path: String) -> void:
	var music: AudioStream
	var ambience: AudioStream
	var music_gain := MUSIC_GAIN
	var music_fade_seconds := FADE_SECONDS
	if path == MENU_SCENE:
		music = MENU_MUSIC
	elif path.begins_with(CORAL_DIRECTORY):
		ambience = CORAL_AMBIENCE
		if _active_raids.is_empty():
			music = _coral_track
		else:
			music = RAID_MUSIC
			music_gain = BOSS_GAIN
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
	if _boss_music != BossMusic.EXPLORATION:
		# Silence has no track, so the region's music fades out.
		music = _boss_tracks(path).get(_boss_music)
		music_gain = TEMPEST_GAIN if _boss_music == BossMusic.PHASE_THREE else BOSS_GAIN
		if _boss_music == BossMusic.SILENCE:
			music_fade_seconds = BOSS_SILENCE_FADE_SECONDS
	var exploring := _active_raids.is_empty() and _boss_music == BossMusic.EXPLORATION
	var market_music := _is_silas_market and exploring
	if market_music:
		music = SILAS_MARKET_MUSIC
	_music_fade = _set_track(_music, music, music_gain, music_fade_seconds, _music_fade)
	_ambience_fade = _set_track(_ambience, ambience, AMBIENCE_GAIN, FADE_SECONDS, _ambience_fade)
	var gulls_enabled := not market_music and (path == COVE_SCENE or (_is_coral and exploring))
	if gulls_enabled == _gulls_enabled:
		return
	_gulls_enabled = gulls_enabled
	_gull_player.stop()
	_gull_seconds = randf_range(GULL_MIN_INTERVAL_SECONDS, GULL_MAX_INTERVAL_SECONDS)


## Fight tracks of the region a room belongs to; empty where bosses have no music.
func _boss_tracks(path: String) -> Dictionary[BossMusic, AudioStream]:
	if path.begins_with(CORAL_DIRECTORY):
		return CORAL_BOSS_TRACKS
	if path.begins_with(SWAMP_DIRECTORY):
		return SWAMP_BOSS_TRACKS
	return {}


func _start_coral_track() -> void:
	_coral_track = CORAL_TRACKS[_next_coral_index]
	_next_coral_index = (_next_coral_index + 1) % CORAL_TRACKS.size()


func _on_music_finished(player: AudioStreamPlayer) -> void:
	if player != _music[0] or _coral_track == null or player.stream != _coral_track:
		return
	player.stream = null
	_coral_track = null
	_coral_break_seconds = randf_range(CORAL_BREAK_MIN_SECONDS, CORAL_BREAK_MAX_SECONDS)


func _make_player(player_name: String, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus
	player.volume_linear = 0.0
	add_child(player)
	return player


func _set_track(
	players: Array[AudioStreamPlayer], stream: AudioStream, gain: float, seconds: float, fade: Tween
) -> Tween:
	if players[0].stream == stream:
		return fade
	if fade != null and fade.is_valid():
		fade.kill()
	fade = create_tween().set_parallel().set_ignore_time_scale(true)
	fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	players.reverse()
	var incoming := players[0]
	if incoming.stream != stream or not incoming.playing:
		incoming.stop()
		incoming.stream = stream
		incoming.volume_linear = 0.0
		if stream != null:
			incoming.play()
	if stream != null:
		fade.tween_property(incoming, "volume_linear", gain, seconds)
	var outgoing := players[1]
	if outgoing.playing:
		fade.tween_property(outgoing, "volume_linear", 0.0, seconds)
		fade.tween_callback(_stop_track.bind(outgoing)).set_delay(seconds)
	else:
		_stop_track(outgoing)
	return fade


func _stop_track(player: AudioStreamPlayer) -> void:
	player.stop()
	player.stream = null
