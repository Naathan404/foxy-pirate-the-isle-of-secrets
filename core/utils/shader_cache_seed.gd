extends RefCounted
## Shortens the first launch on desktop, when no shader of the game has been compiled yet.
##
## Before the variant a room needs, Godot's Compatibility renderer compiles four general ones that
## no room draws, for every shader. It skips them for a shader its disk cache already knows, even
## if the entry holds no program, so this writes such empty entries for the shaders of the game.
## What is drawn does not change: the needed variant is still compiled, then saved, as usual. A
## shader missing from the list costs what it did before, and an outdated entry is never read.
##
## The list is written by `tools/performance/list_game_shaders.gd`; run it after adding rooms,
## enemies or effects. The Web has no such cache: its engine build leaves the general ones out.

const LIST_PATH := "res://core/utils/shader_cache_seed.json"
const CACHE_DIRECTORY := "user://shader_cache"
const CACHE_EXTENSION := ".cache"
## An empty file named after the list that was written, one in each folder of the cache.
const MARKER_PREFIX := "seeded_"
const WEB_FEATURE := "web"
const HEADLESS_DISPLAY := "headless"
const DESKTOP_GL_DRIVER := "opengl3"
const DESKTOP_GL_KEY := "gl"
## ANGLE and OpenGL ES get other shader code than desktop OpenGL.
const EMBEDDED_GL_KEY := "gles"
## Start of a cache file in Godot 4.7: "GLSC", then the format version. Another engine version
## finds a wrong number and compiles as usual.
const FILE_MAGIC := "GLSC"
const FILE_VERSION := 3


## Call before anything 3D is drawn. After the first launch it only looks for its markers. The
## renderer has one folder for each graphics driver and engine version it has met.
static func write_missing() -> void:
	if OS.has_feature(WEB_FEATURE) or DisplayServer.get_name() == HEADLESS_DISPLAY:
		return
	if not DirAccess.dir_exists_absolute(CACHE_DIRECTORY) or not FileAccess.file_exists(LIST_PATH):
		return
	var list_key := get_list_key()
	var marker := "%s%s_%s" % [MARKER_PREFIX, list_key, FileAccess.get_md5(LIST_PATH)]
	var folders := PackedStringArray()
	for shader_class: String in DirAccess.get_directories_at(CACHE_DIRECTORY):
		var class_folder := CACHE_DIRECTORY.path_join(shader_class)
		for build: String in DirAccess.get_directories_at(class_folder):
			var folder := class_folder.path_join(build)
			if not FileAccess.file_exists(folder.path_join(marker)):
				folders.append(folder)
	if folders.is_empty():
		return
	var lists: Dictionary = (load(LIST_PATH) as JSON).data
	var classes: Dictionary = lists.get(list_key, {})
	for folder: String in folders:
		var entry: Dictionary = classes.get(folder.get_base_dir().get_file(), {})
		if not entry.is_empty():
			_write_entries(folder, entry)
		FileAccess.open(folder.path_join(marker), FileAccess.WRITE)


static func get_list_key() -> String:
	var is_desktop_gl := (
		RenderingServer.get_current_rendering_driver_name() == DESKTOP_GL_DRIVER
	)
	return DESKTOP_GL_KEY if is_desktop_gl else EMBEDDED_GL_KEY


## A valid cache file whose every variant lists zero programs.
static func build_empty_entry(variant_count: int) -> PackedByteArray:
	var content := FILE_MAGIC.to_ascii_buffer()
	var numbers := PackedInt32Array([FILE_VERSION, variant_count])
	numbers.resize(numbers.size() + variant_count)
	content.append_array(numbers.to_byte_array())
	return content


## Entries that exist hold real programs and are left alone.
static func _write_entries(folder: String, entry: Dictionary) -> void:
	var content := build_empty_entry(int(entry.variants))
	for shader: String in entry.shaders:
		var path := folder.path_join(shader + CACHE_EXTENSION)
		if FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(content)
