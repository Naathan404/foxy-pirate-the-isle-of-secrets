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
