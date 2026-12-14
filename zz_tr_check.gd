extends SceneTree
func _init() -> void:
	for p in ["res://dialog/localization/dialogue_vi.tres", "res://dialog/localization/dialogue_en.tres"]:
		var t := load(p) as Translation
		print(p.get_file(), " ", t.get_message_list().size(), " | ", t.get_message("PICO_CORAL_P05B_010"), " | ", t.get_message("PICO_SEAL_WISH_002"))
	quit()
