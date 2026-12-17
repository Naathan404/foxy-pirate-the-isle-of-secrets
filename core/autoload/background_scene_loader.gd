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

## A queued load ended; `scene` is null when it failed, was dropped from the queue or is not a
## scene.
signal scene_loaded(path: String, scene: PackedScene)

## Absent from the single-threaded Web build, where a "threaded" load blocks its caller.
const THREADS_FEATURE := "threads"
const HEADLESS_DISPLAY := "headless"
## Held by every room, and the largest set of scripts in the game.
const SHARED_SCENE_PATH := "res://gameplay/player/foxy.tscn"
## Read after Foxy, in this order: Foxy's Spine skeleton, which Foxy loads on entering a room, and
## the effect warmup run behind the first arrival. Neither is a dependency of a scene.
const SHARED_RESOURCE_PATHS: Array[String] = [
	"res://assets/spine/foxy_anim_spine/foxy_skeleton.tres",
	"res://gameplay/enemies/enemy_effect_warmup.gd",
]
const SCENE_TYPE := "PackedScene"
const SCENE_EXTENSIONS: Array[String] = ["tscn", "scn"]

## Scenes waiting to load, in order. The first one is loading when `_running_path` names it.
var _queue: Array[String] = []
var _running_path := ""
var _loaded: Dictionary[String, Resource] = {}


static func can_load_in_background() -> bool:
	return OS.has_feature(THREADS_FEATURE)


## The only way scenes are handed to the threaded loader; see the class description.
static func request(path: String) -> Error:
	var use_sub_threads := DisplayServer.get_name() != HEADLESS_DISPLAY
	var type_hint := SCENE_TYPE if SCENE_EXTENSIONS.has(path.get_extension()) else ""
	return ResourceLoader.load_threaded_request(path, type_hint, use_sub_threads)


func _ready() -> void:
	set_process(false)


## A load cut off by quitting fails with parse errors; let it finish first.
func _exit_tree() -> void:
	if not _running_path.is_empty():
		ResourceLoader.load_threaded_get(_running_path)
	_running_path = ""
	_queue.clear()
	_loaded.clear()


## Runs only while loads are queued.
func _process(_delta: float) -> void:
	_advance()


func is_idle() -> bool:
	return _queue.is_empty()


func is_running() -> bool:
	return not _running_path.is_empty()


## The load running now, or an empty string.
func get_running_path() -> String:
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


## Waits until the queue is empty or `max_seconds` have passed, whichever comes first.
func wait_until_idle(max_seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + int(max_seconds * 1000.0)
	while not is_idle() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


## Forgets loaded scenes and queued loads outside `kept`. A load already running goes on, and
## Foxy is kept, so the next room never has to read Foxy again.
func keep_only(kept: Array[String]) -> void:
	var shared := _get_shared_paths()
	for path: String in _loaded.keys():
		if not kept.has(path) and not shared.has(path):
			_loaded.erase(path)
	cancel_queued(kept)


## Drops queued loads that have not started, except `kept` and the shared ones.
func cancel_queued(kept: Array[String] = []) -> void:
	var shared := _get_shared_paths()
	for path: String in _queue.duplicate():
		if path != _running_path and not kept.has(path) and not shared.has(path):
			_queue.erase(path)
			scene_loaded.emit(path, null)


## When `path` is the load running now, its caller reads it with ResourceLoader from here on.
func take_running(path: String) -> bool:
	if path.is_empty() or _running_path != path:
		return false
	_queue.erase(path)
	_running_path = ""
	set_process(not _queue.is_empty())
	return true


## Returns the scene once loaded, or null. Waits for the queue on threaded builds; elsewhere it
## loads at once, like a plain `load`.
func load_scene(path: String) -> PackedScene:
	if _loaded.has(path):
		return _loaded[path] as PackedScene
	if not can_load_in_background() or ResourceLoader.has_cached(path):
		return load(path) as PackedScene
	enqueue([path])
	if not _queue.has(path):
		return _loaded.get(path)
	var result: Array = ["", null]
	while result[0] != path:
		result = await scene_loaded
	return result[1]


## Collects the running load once it ends, then starts the next queued one.
func _advance() -> void:
	if not _running_path.is_empty():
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
		scene_loaded.emit(path, resource as PackedScene)
	while _running_path.is_empty() and not _queue.is_empty():
		var next := _queue[0]
		if request(next) == OK:
			_running_path = next
		else:
			_queue.remove_at(0)
			scene_loaded.emit(next, null)
	set_process(not _queue.is_empty())


static func _get_shared_paths() -> Array[String]:
	var paths: Array[String] = [SHARED_SCENE_PATH]
	paths.append_array(SHARED_RESOURCE_PATHS)
	return paths
