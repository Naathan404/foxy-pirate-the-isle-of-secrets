extends RefCounted
## Which files a scene or resource file names. Asking the engine means opening the file, so each
## answer is kept: game files do not change while the game runs.

## The only kinds of file the engine lists dependencies for. A script preloads its files itself.
const LISTED_EXTENSIONS: PackedStringArray = ["tscn", "scn", "tres", "res"]
## A Spine atlas reads its pages without naming them to the engine: "silas.png", "silas2.png" and
## so on, next to "silas.atlas".
const ATLAS_EXTENSION := "atlas"
const ATLAS_PAGE_EXTENSION := ".png"
const PART_SEPARATOR := "::"
const PATH_PART := 2

static var _paths_by_file: Dictionary[String, PackedStringArray] = {}


static func get_paths(path: String) -> PackedStringArray:
	if _paths_by_file.has(path):
		return _paths_by_file[path]
	var paths := PackedStringArray()
	if LISTED_EXTENSIONS.has(path.get_extension()):
		for dependency: String in ResourceLoader.get_dependencies(path):
			var target := _get_target(dependency)
			if not target.is_empty() and not paths.has(target):
				paths.append(target)
	elif path.get_extension() == ATLAS_EXTENSION:
		paths = _get_atlas_pages(path)
	_paths_by_file[path] = paths
	return paths


## The files below a scene, down to the last one, and the scene itself. Nothing is looked up
## below the files in `skipped`.
static func get_all_paths(path: String, skipped: PackedStringArray = []) -> Array[String]:
	var found: Dictionary[String, bool] = {path: true}
	var stack: Array[String] = [path]
	while not stack.is_empty():
		for needed: String in get_paths(stack.pop_back()):
			if not found.has(needed) and not skipped.has(needed):
				found[needed] = true
				stack.append(needed)
	return found.keys()


static func _get_atlas_pages(path: String) -> PackedStringArray:
	var pages := PackedStringArray()
	var page := path.get_basename() + ATLAS_PAGE_EXTENSION
	while ResourceLoader.exists(page):
		pages.append(page)
		page = "%s%d%s" % [path.get_basename(), pages.size() + 1, ATLAS_PAGE_EXTENSION]
	return pages


## A dependency reads as "uid://...::Type::res://path" or as a plain path.
static func _get_target(dependency: String) -> String:
	if not dependency.contains(PART_SEPARATOR):
		return dependency
	var path := dependency.get_slice(PART_SEPARATOR, PATH_PART)
	if not path.is_empty():
		return path
	var uid := ResourceUID.text_to_id(dependency.get_slice(PART_SEPARATOR, 0))
	return ResourceUID.get_id_path(uid) if ResourceUID.has_id(uid) else ""
