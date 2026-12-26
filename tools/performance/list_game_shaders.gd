extends SceneTree
## Rewrites `core/utils/shader_cache_seed.json`, the list of the game's shaders that makes the
## first launch on Windows and macOS shorter; see `core/utils/shader_cache_seed.gd`.
## Run it after adding rooms, enemies, weapons, charms or effects.
##
## It visits every room with every charm unlocked, then lists the shaders Godot compiled. Give it
## a new data folder, so that shaders the game no longer has are left out. Run it once for each
## driver, windowed and undisturbed (a minimised window draws nothing). In PowerShell:
##   $env:APPDATA = "$env:TEMP\foxy_shaders_gl"; mkdir $env:APPDATA
##   godot --path . --rendering-driver opengl3 -s tools/performance/list_game_shaders.gd
##   $env:APPDATA = "$env:TEMP\foxy_shaders_angle"; mkdir $env:APPDATA
##   godot --path . --rendering-driver opengl3_angle -s tools/performance/list_game_shaders.gd

const SHADER_CACHE_SEED := preload("res://core/utils/shader_cache_seed.gd")
const BIOMES_FOLDER := "res://world/biomes"
## Every biome keeps its rooms in a folder of this name.
const ROOMS_FOLDER := "map"
const OTHER_ROOMS: Array[String] = ["res://world/biomes/tutorial/wake_shore.tscn"]
const SCENE_EXTENSION := "tscn"
## Godot compiles general variants that nothing draws only for these two kinds of shader.
const SHADER_CLASSES: Array[String] = ["SceneShaderGLES3", "ParticlesShaderGLES3"]
## The default material, which the renderer compiles before the game starts.
const BUILT_IN_SCENE_SHADERS := 1
## Where a cache file holds its number of variants, after the magic and the format version.
const VARIANT_COUNT_OFFSET := 8
const STAY_SECONDS := 0.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if _find_compiled(SHADER_CLASSES[0]).size() > BUILT_IN_SCENE_SHADERS:
		push_error("list_game_shaders: use a new data folder; see the top of the script.")
		quit(1)
		return
	var manager := root.get_node("GameManager")
	manager.set_debug_all_charms_granted(true)
	var rooms := _find_rooms()
	for index in rooms.size():
		print("%d/%d %s" % [index + 1, rooms.size(), rooms[index]])
		if manager.change_scene(rooms[index]):
			await manager.scene_transition_finished
			await create_timer(STAY_SECONDS, true).timeout
	_write_list()
	quit()


func _find_rooms() -> Array[String]:
	var rooms := OTHER_ROOMS.duplicate()
	for biome: String in DirAccess.get_directories_at(BIOMES_FOLDER):
		var folder := BIOMES_FOLDER.path_join(biome).path_join(ROOMS_FOLDER)
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == SCENE_EXTENSION:
				rooms.append(folder.path_join(file))
	return rooms


## The lists of the other drivers stay as they are.
func _write_list() -> void:
	var lists: Dictionary = {}
	if FileAccess.file_exists(SHADER_CACHE_SEED.LIST_PATH):
		lists = JSON.parse_string(FileAccess.get_file_as_string(SHADER_CACHE_SEED.LIST_PATH))
	var classes: Dictionary = {}
	for shader_class: String in SHADER_CLASSES:
		var compiled := _find_compiled(shader_class)
		var shaders := compiled.keys()
		shaders.sort()
		if not shaders.is_empty():
			classes[shader_class] = {"variants": compiled[shaders[0]], "shaders": shaders}
			print("%s: %d shaders" % [shader_class, shaders.size()])
	lists[SHADER_CACHE_SEED.get_list_key()] = classes
	for driver_classes: Dictionary in lists.values():
		for entry: Dictionary in driver_classes.values():
			entry.variants = int(entry.variants)
	var file := FileAccess.open(SHADER_CACHE_SEED.LIST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(lists, "\t") + "\n")


## Name to number of variants for the shaders of one kind that hold a program. The empty entries
## written from the last list are left out.
func _find_compiled(shader_class: String) -> Dictionary[String, int]:
	var shaders: Dictionary[String, int] = {}
	var class_folder := SHADER_CACHE_SEED.CACHE_DIRECTORY.path_join(shader_class)
	for build: String in DirAccess.get_directories_at(class_folder):
		var folder := class_folder.path_join(build)
		for name: String in DirAccess.get_files_at(folder):
			if not name.ends_with(SHADER_CACHE_SEED.CACHE_EXTENSION):
				continue
			var content := FileAccess.get_file_as_bytes(folder.path_join(name))
			var variant_count := content.decode_u32(VARIANT_COUNT_OFFSET)
			if content != SHADER_CACHE_SEED.build_empty_entry(variant_count):
				shaders[name.get_basename()] = variant_count
	return shaders
