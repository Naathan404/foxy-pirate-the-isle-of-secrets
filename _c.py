from _edit import sub
sub('_preview.gd','''	await sandbox.press_action(&"ui_cancel")
	await _wait(1.0)
	var pause := sandbox.manager.player''','''	await _click_dialogue()
	await sandbox.press_action(&"ui_cancel")
	await _wait(1.0)
	var pause := sandbox.manager.player''')
sub('_preview.gd','''## Uses the real settings page''','''func _click_dialogue() -> void:
	store.touch_controls = true
	await _wait(0.5)
	var ui: Node = root.find_children("*", "CanvasLayer", true, false).filter(
		func(node: Node) -> bool: return node.is_in_group(&"mobile_dialogue_ui")
	)[0]
	var clicks := 0
	var steps: Array[int] = []
	while ui.get("talking") and clicks < 16:
		var before: int = ui.get("_line_index")
		_mouse(Vector2(640, 250), true)
		await _wait(0.08)
		_mouse(Vector2(640, 250), false)
		await _wait(0.5)
		clicks += 1
		if ui.get("talking"):
			steps.append(int(ui.get("_line_index")) - before)
	print("  mouse dialogue: clicks ", clicks, " line steps ", steps, " walking ",
		ui.get("_allow_movement"), " still talking ", ui.get("talking"))
	store.touch_controls = false
	await _wait(0.3)


## Uses the real settings page''')
