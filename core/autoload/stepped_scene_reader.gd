extends RefCounted
## Reads scenes a few files at a time, for builds without threads such as the Web export.
##
## There, `load()` returns only once a scene and everything it needs are read, which froze the
## loading chart and the music for seconds. Here a file is read after the files it names, so one
## step costs one image or one script, and frames are drawn between the steps.

const RESOURCE_DEPENDENCIES := preload("res://core/utils/resource_dependencies.gd")
## How long a file takes next to the small ones, measured on the Web, so that the progress moves
## evenly. Every other kind counts as 1.
const WEIGHTS: Dictionary[String, int] = {"gd": 35, "png": 17, "webp": 17}

## Files on the way down to the ones that need nothing else; the last one is next.
var _stack: Array[String] = []
## Every file met so far. True until it has its place in `_order`.
var _open_files: Dictionary[String, bool] = {}
## The files to read, each one after those it names.
var _order: Array[String] = []
var _read_count := 0
var _total_weight := 0
var _read_weight := 0
## What was read so far: the engine drops a resource that nobody holds.
var _held: Array[Resource] = []


func _init(paths: Array[String]) -> void:
	_stack.assign(paths)
	_stack.reverse()


## Reads for about `budget_msec`, at least one file. Returns whether everything has been read.
func advance(budget_msec: int) -> bool:
	var deadline := Time.get_ticks_msec() + budget_msec
	while not is_finished():
		if _stack.is_empty():
			_read_next()
		else:
			_list_next()
		if Time.get_ticks_msec() >= deadline:
			break
	return is_finished()


func is_finished() -> bool:
	return _stack.is_empty() and _read_count == _order.size()


## From 0 to 1. Stays at 0 while the files are still being listed.
func get_progress() -> float:
	if not _stack.is_empty() or _total_weight == 0:
		return 0.0
	return float(_read_weight) / _total_weight


func _list_next() -> void:
	var path := _stack[-1]
	if _open_files.has(path):
		_stack.pop_back()
		if _open_files[path]:
			_open_files[path] = false
			_order.append(path)
			_total_weight += _get_weight(path)
		return
	_open_files[path] = true
	if ResourceLoader.has_cached(path):
		return
	# The first file named goes on last, to be read first.
	var needed := RESOURCE_DEPENDENCIES.get_paths(path)
	for index in range(needed.size() - 1, -1, -1):
		if not _open_files.has(needed[index]):
			_stack.append(needed[index])


func _read_next() -> void:
	var path := _order[_read_count]
	_read_count += 1
	_read_weight += _get_weight(path)
	_held.append(ResourceLoader.load(path))


static func _get_weight(path: String) -> int:
	return WEIGHTS.get(path.get_extension(), 1)
