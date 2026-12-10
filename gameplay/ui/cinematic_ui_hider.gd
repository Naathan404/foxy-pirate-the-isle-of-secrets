class_name CinematicUiHider
extends RefCounted
## Clears the screen for a cinematic: every shown CanvasLayer (HUD, prompts, sign cards, quest
## panels) and every world-space hint in WORLD_UI_GROUP. restore() shows exactly those again.
## Overlays created after hide_all(), such as a completion banner, are left alone.

## World-space hints drawn in the 3D scene (guide arrows, floating labels) join this group.
const WORLD_UI_GROUP := &"world_ui"

var _hidden: Array[Node] = []


func hide_all(tree: SceneTree) -> void:
	restore()
	for layer: Node in tree.root.find_children("*", "CanvasLayer", true, false):
		_hide(layer)
	for hint: Node in tree.get_nodes_in_group(WORLD_UI_GROUP):
		_hide(hint)


func restore() -> void:
	for node: Node in _hidden:
		if is_instance_valid(node):
			node.set(&"visible", true)
	_hidden.clear()


func _hide(node: Node) -> void:
	# Only CanvasLayer, CanvasItem and Node3D are collected; each has a `visible` property.
	if not bool(node.get(&"visible")):
		return
	node.set(&"visible", false)
	_hidden.append(node)
