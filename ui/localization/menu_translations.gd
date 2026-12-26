extends RefCounted
## Menu-only pilot. Stable IDs keep translations separate from gameplay text.

const LOCALES: Array[String] = ["en", "vi"]
const BASE_THEME := preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
const VIETNAMESE_FONT := preload("res://dialog/ui/dialogue_body_font.tres")
const MESSAGES := {
	"SETTINGS_CHARM_READY_SOUND": ["Charm ready sound", "Âm báo bùa hồi xong"],
	"MENU_CONTINUE": ["Continue", "Tiếp tục"],
	"MENU_NEW_GAME": ["New Game", "Chơi mới"],
	"MENU_SKIP_TUTORIAL": ["Skip Tutorial", "Bỏ qua hướng dẫn"],
	"MENU_SKIP_TUTORIAL_HINT":
	[
		(
			"Skip the shore and Cove lessons.\n"
			+ "Start with a dagger and at least one healing potion.\n"
			+ "Refill health and stamina, and open the path to Coral Valley."
		),
		(
			"Bỏ qua hướng dẫn ở bờ biển và Vịnh.\n"
			+ "Có sẵn dao găm và ít nhất 1 thuốc hồi máu.\n"
			+ "Hồi đầy máu và thể lực, mở đường sang Thung Lũng San Hô."
		),
	],
	"MENU_SETTINGS": ["Settings", "Cài đặt"],
	"MENU_QUIT": ["Quit", "Thoát"],
	"MENU_ALPHA": ["ALPHA TEST 0.3", "ALPHA TEST 0.3"],
	"MENU_WIP": ["Work in progress", "Đang phát triển"],
	"MENU_TAGLINE":
	[
		"Ambition takes us to new horizons.\nObsession keeps us trapped in place.",
		"Khát vọng đưa ta đến những chân trời mới.\nChấp niệm khiến ta mãi mãi mắc kẹt tại một nơi.",
	],
	"MENU_PROMPT": ["Press any button to continue", "Nhấn phím bất kỳ để tiếp tục"],
	"MENU_BACK": ["Back", "Quay lại"],
	"MENU_CANCEL": ["Cancel", "Hủy"],
	"MENU_START": ["Start", "Bắt đầu"],
	"DIFFICULTY_TITLE": ["Choose your difficulty", "Chọn độ khó"],
	"DIFFICULTY_RELAXED": ["Relaxed", "Thư giãn"],
	"DIFFICULTY_ADVENTURE": ["Adventure", "Phiêu lưu"],
	"DIFFICULTY_CHALLENGE": ["Challenge", "Thử thách"],
	"DIFFICULTY_RELAXED_DESCRIPTION":
	[
		"Explore at your own pace.\nYou take less damage, and enemies are easier to defeat.",
		"Thoải mái khám phá hòn đảo.\nBạn mất ít máu khi trúng đòn, kẻ địch cũng dễ hạ hơn.",
	],
	"DIFFICULTY_ADVENTURE_DESCRIPTION":
	[
		"For explorers who enjoy a good fight.\nWatch your enemies and pick your moment to strike.",
		"Dành cho người thích khám phá lẫn chiến đấu.\nQuan sát kẻ địch và chọn lúc phản công.",
	],
	"DIFFICULTY_CHALLENGE_DESCRIPTION":
	[
		"Enemies have more health and deal more damage.\nEvery missed dodge comes at a cost.",
		"Kẻ địch có nhiều máu hơn và đánh mạnh hơn.\nHãy né đòn thật cẩn thận.",
	],
	"DIFFICULTY_LOCK_WARNING":
	[
		"You won't be able to change the difficulty during this adventure.",
		"Bạn không thể đổi độ khó sau khi bắt đầu chuyến đi.",
	],
	"DIFFICULTY_LABEL": ["Difficulty: %s", "Độ khó: %s"],
	"MENU_ERASE": ["Erase", "Xóa"],
	"MENU_ERASE_HINT": ["Erase this save", "Xóa bản lưu này"],
	"MENU_CONTINUE_WHICH": ["Continue which voyage?", "Tiếp tục chuyến đi nào?"],
	"MENU_NEW_WHERE": ["Start a new voyage in", "Chọn ô lưu cho chuyến đi mới"],
	"MENU_EMPTY": ["Empty slot", "Ô lưu trống"],
	"MENU_DAMAGED": ["Damaged save", "Bản lưu bị lỗi"],
	"MENU_NOTHING_SAVED": ["Nothing saved here yet.", "Chưa có bản lưu tại đây."],
	"MENU_FRESH_VOYAGE": ["Start a new voyage in this slot.", "Bắt đầu hành trình mới ở ô này."],
	"MENU_SAVED_AT": ["Saved %s", "Đã lưu lúc %s"],
	"MENU_SAVE_PROGRESS":
	["HP %s · %d gold · Places explored: %d", "HP %s · %d vàng · Đã khám phá: %d nơi"],
	"MENU_NO_SAVE":
	[
		"No saved game. Rest at a campfire in a safe room to save.",
		"Chưa có bản lưu. Nghỉ tại lửa trại trong phòng an toàn để lưu game.",
	],
	"MENU_SAVE_SUMMARY": ["Slot %d · %s · %s", "Ô lưu %d · %s · %s"],
	"MENU_BAD_SLOT": ["Slot %d cannot be loaded (%s).", "Không tải được ô lưu %d (%s)."],
	"MENU_READ_ERROR": ["Could not read save data (%s).", "Không đọc được bản lưu (%s)."],
	"MENU_ERASE_QUESTION":
	[
		"Erase Slot %d forever? This cannot be undone.",
		"Xóa vĩnh viễn ô lưu %d? Không thể hoàn tác.",
	],
	"MENU_OVERWRITE_QUESTION":
	[
		"Slot %d is in use. Its save is replaced the first time you Rest & Save.",
		"Ô lưu %d đang được dùng. Bản lưu sẽ bị thay thế khi bạn Nghỉ và lưu lần đầu.",
	],
	"MENU_ERASE_ERROR": ["Could not erase (%s).", "Không xóa được bản lưu (%s)."],
	"MENU_LOAD_ERROR":
	[
		"Could not continue (%s). Your save file was not changed.",
		"Không thể tiếp tục (%s). Bản lưu của bạn vẫn được giữ nguyên.",
	],
	"SETTINGS_GENERAL": ["General", "Chung"],
	"SETTINGS_AUDIO": ["Audio", "Âm thanh"],
	"SETTINGS_GRAPHICS": ["Graphics", "Đồ họa"],
	"SETTINGS_CONTROLS": ["Controls", "Điều khiển"],
	"SETTINGS_LANGUAGE": ["Language", "Ngôn ngữ"],
	"SETTINGS_SHOW_FPS": ["Show FPS", "Hiển thị FPS"],
	"SETTINGS_SHAKE": ["Camera shake", "Độ rung camera"],
	"SETTINGS_CURSOR_SIZE": ["Cursor size", "Kích thước con trỏ"],
	"SETTINGS_CURSOR_SIZE_DEFAULT": ["150% (Default)", "150% (Mặc định)"],
	"SETTINGS_PILOT":
	[
		"Language applies to menus, dialogue and gameplay text.",
		"Ngôn ngữ áp dụng cho menu, hội thoại và chữ trong game.",
	],
	"SETTINGS_DEFAULTS": ["Restore defaults", "Khôi phục mặc định"],
	"SETTINGS_RESTORED": ["Defaults restored.", "Đã khôi phục mặc định."],
	"SETTINGS_SAVE_ERROR": ["Could not save settings (%s).", "Không lưu được cài đặt (%s)."],
	"SETTINGS_CAPTURE": ["Press an input  /  Esc to cancel", "Nhấn phím muốn gán  /  Esc để hủy"],
	"SETTINGS_SCHEME": ["Control style", "Kiểu điều khiển"],
	"SETTINGS_SCHEME_PC": ["PC", "Máy tính"],
	"SETTINGS_SCHEME_MOBILE": ["Mobile", "Điện thoại"],
	"SETTINGS_PREVIEW_MOBILE":
	[
		"Preview only: keys do not move Foxy. Click the on-screen buttons.",
		"Đang xem thử: phím không điều khiển Foxy. Hãy bấm các nút trên màn hình."
	],
	"SETTINGS_PREVIEW_PC":
	[
		"Preview only: touch cannot control Foxy. Tap Pause to switch back.",
		"Đang xem thử: không điều khiển được Foxy. Chạm Tạm dừng để đổi lại."
	],
	"SETTINGS_BIND_INFO":
	[
		"Select a binding to change it. Escape returns to the menu.",
		"Chọn một phím để thay đổi. Nhấn Esc để quay lại menu.",
	],
	"SETTINGS_BROWSER":
	[
		"Window mode and VSync are managed by your browser.",
		"Chế độ cửa sổ và VSync do trình duyệt quản lý.",
	],
	"SETTINGS_LISTENING": ["Listening…", "Đang chờ phím…"],
	"SETTINGS_CANCEL_CAPTURE": ["%s  Esc to cancel.", "%s  Esc để hủy."],
	"SETTINGS_AVAILABLE_KEY": ["Choose an unused key.", "Hãy chọn một phím chưa được gán."],
	"SETTINGS_AVAILABLE_INPUT":
	["Choose an unused key or mouse button.", "Chọn một phím hoặc nút chuột chưa được gán."],
	"SETTINGS_CONFLICT": ["%s already uses that input.", "Phím hoặc nút này đã được gán cho %s."],
	"SETTINGS_WINDOW": ["Window mode", "Chế độ hiển thị"],
	"SETTINGS_WINDOWED": ["Windowed", "Cửa sổ"],
	"SETTINGS_FULLSCREEN": ["Fullscreen", "Toàn màn hình"],
	"SETTINGS_VSYNC": ["VSync", "VSync"],
	"SETTINGS_OFF": ["Off", "Tắt"],
	"SETTINGS_ON": ["On", "Bật"],
	"SETTINGS_UNLIMITED": ["Unlimited", "Không giới hạn"],
	"SETTINGS_FRAME_LIMIT": ["Frame limit", "Giới hạn FPS"],
	"SETTINGS_MSAA": ["3D anti-aliasing", "Khử răng cưa 3D"],
	"SETTINGS_QUALITY": ["Graphics quality", "Chất lượng đồ họa"],
	"SETTINGS_QUALITY_HIGH": ["High", "Cao"],
	"SETTINGS_QUALITY_MEDIUM": ["Medium", "Vừa"],
	"SETTINGS_QUALITY_LOW": ["Low", "Thấp"],
	"SETTINGS_QUALITY_INFO":
	[
		"Low: no shadows and slightly softer 3D. Try it if the game lags.",
		"Thấp: tắt bóng đổ, hình 3D mềm hơn một chút. Thử khi game bị giật.",
	],
	"SETTINGS_BUS_MASTER": ["Master", "Âm lượng tổng"],
	"SETTINGS_BUS_MUSIC": ["Music", "Nhạc"],
	"SETTINGS_BUS_SFX": ["SFX", "Hiệu ứng"],
	"SETTINGS_BUS_UI": ["UI", "Giao diện"],
	"SETTINGS_BUS_AMBIENCE": ["Ambience", "Môi trường"],
	"SETTINGS_ACTION_UP": ["Move up", "Di chuyển lên"],
	"SETTINGS_ACTION_LEFT": ["Move left", "Di chuyển trái"],
	"SETTINGS_ACTION_DOWN": ["Move down", "Di chuyển xuống"],
	"SETTINGS_ACTION_RIGHT": ["Move right", "Di chuyển phải"],
	"SETTINGS_ACTION_DASH": ["Dash", "Lướt"],
	"SETTINGS_ACTION_NORMAL_ATTACK": ["Attack", "Tấn công"],
	"SETTINGS_ACTION_SECONDARY_ATTACK": ["Weapon skill", "Kỹ năng vũ khí"],
	"SETTINGS_ACTION_INTERACT": ["Interact", "Tương tác"],
	"SETTINGS_ACTION_CHARM_SLOT_Q": ["Charm slot 1", "Ô bùa 1"],
	"SETTINGS_ACTION_CHARM_SLOT_E": ["Charm slot 2", "Ô bùa 2"],
	"SETTINGS_ACTION_CHARM_SLOT_SPACE": ["Charm slot 3", "Ô bùa 3"],
	"SETTINGS_ACTION_POTION": ["Drink potion", "Uống thuốc"],
	"SETTINGS_ACTION_SWAP_POTION": ["Quick potions", "Chọn nhanh thuốc"],
	"SETTINGS_ACTION_EMOTE": ["Emotes", "Biểu cảm"],
	"SETTINGS_ACTION_INVENTORY": ["Inventory", "Túi đồ"],
	"SETTINGS_ACTION_OPEN_WORLD_MAP": ["The Isle of Secret Map", "Bản đồ Đảo Bí Mật"],
}

static var _vietnamese_theme: Theme


static func apply_theme(control: Control) -> void:
	if TranslationServer.get_locale() != "vi":
		control.theme = BASE_THEME
		return
	if _vietnamese_theme == null:
		_vietnamese_theme = BASE_THEME.duplicate()
		# The English heading font lacks Vietnamese glyphs. Use one complete handwriting font.
		for type: StringName in [
			&"ActionButton",
			&"BannerLabel",
			&"Button",
			&"HeadingLabel",
			&"NameLabel",
			&"TabLabel",
			&"TitleLabel",
		]:
			_vietnamese_theme.set_font(&"font", type, VIETNAMESE_FONT)
	control.theme = _vietnamese_theme


static func register() -> void:
	for index in LOCALES.size():
		var translation := Translation.new()
		translation.locale = LOCALES[index]
		for key: String in MESSAGES:
			translation.add_message(key, MESSAGES[key][index])
		TranslationServer.add_translation(translation)


static func describe_save(saved: SaveGameFile.ReadResult) -> String:
	if saved.is_empty():
		return TranslationServer.translate("MENU_NO_SAVE")
	if saved.error != OK:
		return (
			TranslationServer.translate("MENU_BAD_SLOT")
			% [saved.slot_number, error_string(saved.error)]
		)
	return (
		TranslationServer.translate("MENU_SAVE_SUMMARY")
		% [saved.slot_number, saved.place_name(), saved.local_time()]
	)
