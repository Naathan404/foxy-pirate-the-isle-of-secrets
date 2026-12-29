extends RefCounted
## Shared style resources. Duplicate a style/material before changing it per instance.

const MENU_THEME := preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
const DIALOGUE_PAPER := preload("res://dialog/ui/dialogue_paper.tres")
const DIALOGUE_NAMEPLATE := preload("res://dialog/ui/dialogue_nameplate.tres")
const DIALOGUE_CONTINUE := preload("res://dialog/ui/dialogue_continue.tres")
const DIALOGUE_CONTINUE_TOUCH := preload("res://dialog/ui/dialogue_continue_touch.svg")
const SILHOUETTE_MATERIAL := preload("res://gameplay/inventory/menu/silhouette_material.tres")
## Keep Dialogic scene dependencies lazy until a conversation starts.
const DIALOGUE_STYLE_PATH := "res://dialog/ui/pirate_dialogue_style.tres"
const TOUCH_DIALOGUE_STYLE_PATH := "res://dialog/ui/pirate_dialogue_style_touch.tres"
## Phones are small: dialogue drawn by the game's own code is this much larger on touch. The
## touch Dialogic style holds the same sizes for NPC and boss conversations.
const TOUCH_DIALOGUE_SCALE := 1.2
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")


static func dialogue_style_path() -> String:
	return TOUCH_DIALOGUE_STYLE_PATH if TOUCH_UI.enabled() else DIALOGUE_STYLE_PATH


static func dialogue_scale() -> float:
	return TOUCH_DIALOGUE_SCALE if TOUCH_UI.enabled() else 1.0


## Puts the conversation layout for the controls in use on Dialogic's Styles subsystem.
## Returns the layout in use.
static func use_dialogue_style(styles: Node) -> Node:
	var path := dialogue_style_path()
	var layout: Node = styles.call(&"get_layout_node")
	# Dialogic restyles a related layout in place but hands the overrides to the wrong layers,
	# so a layout built for the other controls is dropped and built again.
	if layout != null and layout.get_meta(&"style", null) != load(path):
		layout.get_parent().remove_child(layout)
		layout.queue_free()
	return styles.call(&"change_style", path) as Node
