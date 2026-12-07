extends RefCounted
## The quest UI's icons. The art is square with a margin around each symbol, imported small.

const MAIN := preload("res://assets/ui/quests/quest_icon/quest_main.png")
const SIDE := preload("res://assets/ui/quests/quest_icon/quest_side.png")
const RUMOR := preload("res://assets/ui/quests/quest_icon/quest_rumor.png")
const COMPLETED := preload("res://assets/ui/quests/quest_icon/quest_completed.png")
const BOARD := preload("res://assets/ui/HUD_Fox/Inventory/QuestItem_Icon_Inven.png")
const STEP_TODO := preload("res://assets/ui/quests/quest_icon/step_todo.png")
const STEP_DONE := preload("res://assets/ui/quests/quest_icon/step_done.png")
const TRACKED := preload("res://assets/ui/quests/quest_icon/tracked.png")
const NEW_DOT := preload("res://assets/ui/quests/quest_icon/new_dot.png")


static func of_quest(quest: StoryQuest, completed: bool) -> Texture2D:
	if completed:
		return COMPLETED
	match quest.category:
		StoryQuest.Category.SIDE:
			return SIDE
		StoryQuest.Category.RUMOR:
			return RUMOR
	return MAIN


## A square, non-interactive picture of `side` pixels.
static func picture(texture: Texture2D, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.custom_minimum_size = Vector2(side, side)
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
