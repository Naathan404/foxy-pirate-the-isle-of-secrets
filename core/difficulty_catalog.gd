class_name DifficultyCatalog
extends RefCounted
## Stable save IDs and designer-authored profiles, shared by combat and menus.

const DEFAULT_ID := &"adventure"
const IDS: Array[StringName] = [&"relaxed", DEFAULT_ID, &"challenge"]
const PROFILES := {
	&"relaxed": preload("res://data/difficulty/relaxed.tres"),
	DEFAULT_ID: preload("res://data/difficulty/adventure.tres"),
	&"challenge": preload("res://data/difficulty/challenge.tres"),
}


static func is_valid(value: Variant) -> bool:
	return (value is String or value is StringName) and PROFILES.has(value)


static func get_profile(id: StringName) -> DifficultyProfile:
	return PROFILES.get(id) as DifficultyProfile


static func describe(id: StringName) -> String:
	return (
		TranslationServer.translate("DIFFICULTY_LABEL")
		% TranslationServer.translate(get_profile(id).name_key)
	)
