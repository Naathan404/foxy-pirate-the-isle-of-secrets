extends RefCounted
## Runtime bridge. The editor implementation is loaded only by the Godot editor binary
## and excluded from exported packages, including debug exports.

const EDITOR_GROUP := &"development_debug_editor"
const EDITOR_SCRIPT := "res://tools/debug/debug_editor.gd"


static func available() -> bool:
	return OS.has_feature("editor") and OS.is_debug_build()


static func captures_player_input(context: Node) -> bool:
	if not available():
		return false
	var editor := context.get_tree().get_first_node_in_group(EDITOR_GROUP)
	return editor != null and editor.captures_player_input()


static func mount(
	context: Node, section: String, control: Control, active: Callable = Callable()
) -> void:
	if not available():
		control.hide()
		return
	# Current Scene builds its children while root is locked. Defer the whole mount,
	# so the dock is ready before controls move and concurrent requests share one dock.
	_mount_deferred.call_deferred(weakref(context), section, weakref(control), active)


static func _mount_deferred(
	context_ref: WeakRef, section: String, control_ref: WeakRef, active: Callable
) -> void:
	var context := context_ref.get_ref() as Node
	var control := control_ref.get_ref() as Control
	if not is_instance_valid(context) or not is_instance_valid(control):
		return
	if (
		not context.is_inside_tree()
		or not control.is_inside_tree()
		or context.is_queued_for_deletion()
		or control.is_queued_for_deletion()
	):
		return
	var tree := context.get_tree()
	var editor := tree.get_first_node_in_group(EDITOR_GROUP)
	if editor == null:
		var implementation := load(EDITOR_SCRIPT) as Script
		editor = implementation.new() as CanvasLayer
		tree.root.add_child(editor)
	editor.mount_control(context, section, control, active)
