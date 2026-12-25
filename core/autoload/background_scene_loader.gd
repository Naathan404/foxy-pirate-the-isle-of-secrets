class_name BackgroundSceneLoader
extends Node
## Reads scenes in the background before they are needed, one at a time, and keeps the results.
##
## Godot 4.7.2's threaded loader can wait forever (measured on a busy machine, cold start):
## - a load without sub-threads that compiles scripts itself stalls in about 1 load in 5;
## - two loads at once that share resources stall in most runs, and every room holds Foxy.
## - a cold load of a room together with Foxy, whose scripts are compiled on several sub-threads
##   at once, stalled in 4 runs of 4; Foxy loaded alone first, then the room, never did.
## So every background scene load uses sub-threads and goes through this queue, and Foxy is
## always read first, alone. Code that also loads scenes in the background must call
## `load_shared_first()` and wait until `is_running()` is false first.
## Resources that every first arrival reads with a plain `load()` are queued right after Foxy and
## kept for the session; read on the main thread, they froze the loading screen for seconds.
## The headless dummy renderer cannot create textures from several threads (it logs null textures
## and wrong RIDs), so headless tests and tools keep the single loader thread.
##
## A texture reaches the graphics card through the main thread, and a scene hands over all of its
## textures within a few frames, which drops frames in play. So the textures of queued scenes are
## read before the scenes: one at a time in play, several at once while `is_covered` is set.
## Textures need no other file, which makes them safe to read together.

const STEPPED_SCENE_READER := preload("res://core/autoload/stepped_scene_reader.gd")
const RESOURCE_DEPENDENCIES := preload("res://core/utils/resource_dependencies.gd")
## Absent from the single-threaded Web build, where a "threaded" load blocks its caller.
const THREADS_FEATURE := "threads"
const HEADLESS_DISPLAY := "headless"
## Held by every room, and the largest set of scripts in the game.
const SHARED_SCENE_PATH := "res://gameplay/player/foxy.tscn"
## Read after Foxy, in this order: Foxy's Spine skeleton, which Foxy loads on entering a room, and
## the effect warmup run behind the first arrival. Neither is a dependency of a scene.
const SHARED_RESOURCE_PATHS: Array[String] = [
	"res://assets/spine/foxy/foxy_skeleton.tres",
	"res://gameplay/enemies/enemy_effect_warmup.gd",
]
const SCENE_TYPE := "PackedScene"
const SCENE_EXTENSIONS: Array[String] = ["tscn", "scn"]
const TEXTURE_EXTENSIONS: Array[String] = ["png", "webp", "jpg", "svg"]
## Other kinds of files that stay as they were read. Scenes and materials do not: a room can
## change them while it is played, so every visit reads those again.
const UNCHANGING_EXTENSIONS: Array[String] = [
	"gdshader", "wav", "ogg", "mp3", "ttf", "otf", "atlas", "spine-json"
]
const TEXTURES_AT_ONCE_COVERED := 8
const TEXTURES_AT_ONCE_IN_PLAY := 1
## How long one frame may read without threads. The loading chart then moves at 20 to 30 frames
## per second, and most of the time still goes into reading.
const STEP_MSEC := 28

## Set while nobody sees the frames that loading drops.
var is_covered := false

## Scenes waiting to load, in order. The first one is loading when `_running_path` names it.
var _queue: Array[String] = []
var _running_path := ""
var _loaded: Dictionary[String, Resource] = {}
## Textures the queued scenes need: still to be read, being read, and read. The last are held
## until the queue is empty, because the engine drops a resource that nobody holds.
var _waiting_textures: Array[String] = []
var _loading_textures: Array[String] = []
var _read_textures: Array[Resource] = []
## Queued scenes whose textures are already in the lists above.
var _scanned_scenes: Array[String] = []
## What `hold_files()` holds, and textures read for scenes that were then taken off the queue.
var _held_files: Array[Resource] = []
## Without threads: holds the files of the scene read last until the next trip.
var _reader: STEPPED_SCENE_READER


static func can_load_in_background() -> bool:
	return OS.has_feature(THREADS_FEATURE)


## The only way scenes are handed to the threaded loader; see the class description.
static func request(path: String) -> Error:
	var type_hint := SCENE_TYPE if SCENE_EXTENSIONS.has(path.get_extension()) else ""
	return ResourceLoader.load_threaded_request(path, type_hint, _can_share_threads())


func _ready() -> void:
	set_process(false)


## A load cut off by quitting fails with parse errors; let it finish first.
func _exit_tree() -> void:
	if not _running_path.is_empty():
		ResourceLoader.load_threaded_get(_running_path)
	for path: String in _loading_textures:
		ResourceLoader.load_threaded_get(path)
	_running_path = ""
	_queue.clear()
	_loaded.clear()
	_loading_textures.clear()
	_forget_textures()
	_held_files.clear()
	_reader = null


## Runs only while loads are queued.
func _process(_delta: float) -> void:
	_advance()


func is_idle() -> bool:
	return _queue.is_empty()


func is_running() -> bool:
	return not get_running_path().is_empty()


## The load running now, or an empty string.
func get_running_path() -> String:
	if _running_path.is_empty() and not _loading_textures.is_empty():
		return _loading_textures[0]
	return _running_path


## Share of the running load already read, from 0 to 1; -1 when nothing is loading.
func get_running_progress() -> float:
	if _running_path.is_empty():
		return -1.0
	var progress: Array = []
	ResourceLoader.load_threaded_get_status(_running_path, progress)
	return float(progress[0]) if not progress.is_empty() else 0.0


func get_loaded(path: String) -> PackedScene:
	return _loaded.get(path) as PackedScene


## Holds the pictures, sounds and shaders of these scenes that are in memory now, and lets go of
## those held before. With the room being left among them, the way back reads very little.
func hold_files(scene_paths: Array[String]) -> void:
	var held: Array[Resource] = []
	for scene_path: String in scene_paths:
		for path: String in RESOURCE_DEPENDENCIES.get_all_paths(scene_path):
			var extension := path.get_extension()
			if not (TEXTURE_EXTENSIONS.has(extension) or UNCHANGING_EXTENSIONS.has(extension)):
				continue
			var file := ResourceLoader.get_cached_ref(path)
			if file != null:
				held.append(file)
	_held_files = held
	_reader = null


## Without threads: reads a scene and the shared resources over several frames, so that the
## request() that follows returns at once. `report` gets the progress of each frame, from 0 to 1.
func read_in_steps(path: String, report: Callable) -> void:
	var paths := _get_shared_paths()
	paths.append(path)
	var reader := STEPPED_SCENE_READER.new(paths)
	while not reader.advance(STEP_MSEC):
		report.call(reader.get_progress())
		await get_tree().process_frame
	for shared_path: String in _get_shared_paths():
		_loaded[shared_path] = ResourceLoader.load(shared_path)
	_reader = reader


## Waits until the textures of the queued scenes are read, but no longer than `max_seconds`.
func wait_for_textures(max_seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + int(max_seconds * 1000.0)
	while (
		not (_waiting_textures.is_empty() and _loading_textures.is_empty())
		and Time.get_ticks_msec() < deadline
	):
		await get_tree().process_frame


## Adds scenes that are neither loaded nor queued. Without threads nothing is queued: each load
## would freeze the game.
func enqueue(paths: Array[String]) -> void:
	if not can_load_in_background():
		return
	load_shared_first()
	for path: String in paths:
		if _loaded.has(path) or _queue.has(path):
			continue
		if ResourceLoader.exists(path, "PackedScene"):
			_queue.append(path)
	_advance()


## Queues Foxy, then the shared resources, ahead of any other scene, unless each is already read
## or under way.
func load_shared_first() -> void:
	if not can_load_in_background():
		return
	var index := 1 if not _running_path.is_empty() else 0
	for path: String in _get_shared_paths():
		if _running_path == path or _loaded.has(path) or ResourceLoader.has_cached(path):
			continue
		_queue.erase(path)
		_queue.insert(index, path)
		index += 1
	_advance()


## Forgets loaded scenes and queued loads outside `kept`. A load already running goes on, and
## Foxy is kept, so the next room never has to read Foxy again.
func keep_only(kept: Array[String]) -> void:
	var shared := _get_shared_paths()
	for path: String in _loaded.keys():
		if not kept.has(path) and not shared.has(path):
			_loaded.erase(path)
	cancel_queued(kept)


## Drops queued loads that have not started, except `kept` and the shared ones. Textures already
## read stay until the next `hold_files()`: the room Foxy is going to may need them.
func cancel_queued(kept: Array[String] = []) -> void:
	var shared := _get_shared_paths()
	for path: String in _queue.duplicate():
		if path != _running_path and not kept.has(path) and not shared.has(path):
			_queue.erase(path)
	_held_files.append_array(_read_textures)
	_forget_textures()


## When `path` is the load running now, its caller reads it with ResourceLoader from here on.
func take_running(path: String) -> bool:
	if path.is_empty() or _running_path != path:
		return false
	_queue.erase(path)
	_running_path = ""
	set_process(not _queue.is_empty())
	return true


## Collects the loads that have ended, then starts what comes next.
func _advance() -> void:
	_collect_scene()
	_collect_textures()
	if _running_path.is_empty():
		_start_textures()
		if _loading_textures.is_empty():
			_start_scene()
	if _queue.is_empty():
		_forget_textures()
	set_process(not _queue.is_empty() or not _loading_textures.is_empty())


func _collect_scene() -> void:
	if _running_path.is_empty():
		return
	var status := ResourceLoader.load_threaded_get_status(_running_path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var path := _running_path
	_queue.erase(path)
	_running_path = ""
	var resource: Resource = null
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		resource = ResourceLoader.load_threaded_get(path)
	if resource != null:
		_loaded[path] = resource


func _start_scene() -> void:
	while _running_path.is_empty() and not _queue.is_empty():
		var next := _queue[0]
		if request(next) == OK:
			_running_path = next
		else:
			_queue.remove_at(0)


func _collect_textures() -> void:
	for path: String in _loading_textures.duplicate():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_loading_textures.erase(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_read_textures.append(ResourceLoader.load_threaded_get(path))


## Foxy and the other shared resources go first and alone, so textures wait until those are read.
func _start_textures() -> void:
	if _queue.is_empty() or _get_shared_paths().has(_queue[0]) or not _can_share_threads():
		return
	for path: String in _queue:
		if not _scanned_scenes.has(path):
			_scanned_scenes.append(path)
			_find_textures(path)
	var limit := TEXTURES_AT_ONCE_COVERED if is_covered else TEXTURES_AT_ONCE_IN_PLAY
	while _loading_textures.size() < limit and not _waiting_textures.is_empty():
		var texture: String = _waiting_textures.pop_front()
		if ResourceLoader.load_threaded_request(texture) == OK:
			_loading_textures.append(texture)


## Adds the textures below a scene that are neither read nor listed yet.
func _find_textures(scene_path: String) -> void:
	var seen: Dictionary[String, bool] = {scene_path: true}
	var stack: Array[String] = [scene_path]
	while not stack.is_empty():
		for path: String in RESOURCE_DEPENDENCIES.get_paths(stack.pop_back()):
			if seen.has(path) or ResourceLoader.has_cached(path):
				continue
			seen[path] = true
			if not TEXTURE_EXTENSIONS.has(path.get_extension()):
				stack.append(path)
			elif not _waiting_textures.has(path):
				_waiting_textures.append(path)


## Leaves alone the ones being read: they end by themselves and are collected.
func _forget_textures() -> void:
	_waiting_textures.clear()
	_read_textures.clear()
	_scanned_scenes.clear()


static func _can_share_threads() -> bool:
	return DisplayServer.get_name() != HEADLESS_DISPLAY


static func _get_shared_paths() -> Array[String]:
	var paths: Array[String] = [SHARED_SCENE_PATH]
	paths.append_array(SHARED_RESOURCE_PATHS)
	return paths
