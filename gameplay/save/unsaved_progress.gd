extends Node
## Compares persistent state only when leaving; no polling and no extra disk writes.

const TEXT := preload("res://ui/localization/game_text.gd")
const EXIT_DIALOG := preload("res://ui/quit/unsaved_exit_dialog.tscn")
const SECONDS_PER_MINUTE := 60

var _session: Node
var _saved_progress: Dictionary = {}
var _saved_at_unix: int = 0
var _dialog: Window
var _was_paused := false
var _mouse_mode: Input.MouseMode


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_session = get_parent()
	get_tree().auto_accept_quit = false
	_dialog = EXIT_DIALOG.instantiate()
	add_child(_dialog)
	_dialog.confirmed.connect(_quit)
	_dialog.canceled.connect(_cancel)
	_refresh_dialog_text()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_request_quit()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(_dialog):
		_refresh_dialog_text()


func reset() -> void:
	_saved_progress.clear()
	_saved_at_unix = 0


func capture_tracking_state() -> Dictionary:
	return {"progress": _saved_progress.duplicate(true), "saved_at": _saved_at_unix}


func restore_tracking_state(tracking: Dictionary) -> void:
	_saved_progress = tracking.progress.duplicate(true)
	_saved_at_unix = int(tracking.saved_at)


func mark_saved(payload: Dictionary) -> void:
	_saved_at_unix = int(payload.saved_at_unix)
	_saved_progress = _comparable(payload)


func mark_loaded(saved_at_unix: int) -> void:
	_saved_at_unix = saved_at_unix
	_saved_progress = _comparable(_session.capture_progress_for_exit())


func has_changes() -> bool:
	if not is_instance_valid(_session.player):
		return false
	return (
		_saved_progress.is_empty()
		or _comparable(_session.capture_progress_for_exit()) != _saved_progress
	)


func leave_message() -> String:
	if not has_changes():
		return TEXT.text("EXIT_PROGRESS_SAVED")
	if _saved_at_unix == 0:
		return TEXT.text("EXIT_NEVER_SAVED")
	var minutes := (
		maxi(0, int(Time.get_unix_time_from_system()) - _saved_at_unix) / SECONDS_PER_MINUTE
	)
	var age := (
		TEXT.text("EXIT_SAVED_JUST_NOW")
		if minutes == 0
		else TEXT.text("EXIT_SAVED_MINUTES_AGO") % minutes
	)
	return age + "\n\n" + TEXT.text("EXIT_UNSAVED_WARNING")


func _comparable(payload: Dictionary) -> Dictionary:
	var progress := payload.duplicate(true)
	progress.erase("saved_at_unix")
	progress.erase("location")
	return progress


func _request_quit() -> void:
	if _dialog.visible or _session.state == _session.State.TRANSITION:
		return
	if not has_changes():
		_quit()
		return
	_was_paused = get_tree().paused
	_mouse_mode = Input.mouse_mode
	if is_instance_valid(_session.player):
		_session.player.clear_gameplay_input()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_dialog_text()
	_dialog.open()


func _refresh_dialog_text() -> void:
	_dialog.set_message(leave_message() if is_instance_valid(_session) else "")


func _cancel() -> void:
	get_tree().paused = _was_paused
	Input.mouse_mode = _mouse_mode
	if is_instance_valid(_session.player):
		_session.player.clear_gameplay_input()


func _quit() -> void:
	get_node("/root/GameSettings").save_preferences()
	get_tree().quit()
