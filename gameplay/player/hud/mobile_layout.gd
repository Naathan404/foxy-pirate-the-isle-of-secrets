extends RefCounted
## Default placement of every touch control plus the player's own changes to it. Shared by the
## gameplay overlay and the layout editor, so both always show the same arrangement.

const MOBILE_BUTTON := preload("res://gameplay/player/hud/mobile_button.gd")
const MOBILE_JOYSTICK := preload("res://gameplay/player/hud/mobile_joystick.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const SKILL_FRAME := preload("res://assets/ui/mobile/skill_frame.png")
const UTILITY_FRAME := preload("res://assets/ui/mobile/utility_frame.png")
const ATTACK_ICON := preload("res://assets/ui/HUD_Fox/Journey/attack_icon.svg")
const BAG_ICON := preload("res://assets/ui/HUD_Fox/Weapons/Backpack_Icon.png")
const DASH_ICON := preload("res://assets/ui/mobile/dash.svg")
const INTERACT_ICON := preload("res://assets/ui/mobile/interact.svg")
const MAP_ICON := preload("res://assets/ui/mobile/map.svg")
const PAUSE_ICON := preload("res://assets/ui/mobile/pause.svg")

const MOVE := &"move"
const ATTACK := &"attack"
const SKILL := &"skill"
const DASH := &"dash"
const INTERACT := &"interact"
const POTION := &"potion"
const SWAP := &"swap_potion"
const INVENTORY := &"inventory"
const MAP := &"open_world_map"
const PAUSE := &"ui_cancel"
const CHARM_IDS: Array[StringName] = [&"charm_0", &"charm_1", &"charm_2"]

const EDGE_MARGIN_PIXELS := 24.0
const SCALE_RANGE := Vector2(0.7, 1.5)
const OPACITY_RANGE := Vector2(0.2, 1.0)
const CHARM_ICON_SCALE := 0.66
const BAG_ICON_SCALE := 0.6
const BOTTOM_LEFT := Vector2(0.0, 1.0)
const MIDDLE_LEFT := Vector2(0.0, 0.5)
const BOTTOM_RIGHT := Vector2.ONE

## Anchor inside the safe area, centre offset from that anchor, diameter. The action buttons
## follow an arc around attack; the menu buttons sit above the stick. Nothing on the right
## reaches above the quest card, and Interact sits inward of the arc for the same reason.
const DEFAULTS := {
	MOVE: [BOTTOM_LEFT, Vector2(132, -124), 196.0],
	ATTACK: [BOTTOM_RIGHT, Vector2(-129, -124), 166.0],
	&"charm_0": [BOTTOM_RIGHT, Vector2(-324, -50), 92.0],
	&"charm_1": [BOTTOM_RIGHT, Vector2(-324, -164), 92.0],
	&"charm_2": [BOTTOM_RIGHT, Vector2(-278, -270), 92.0],
	SKILL: [BOTTOM_RIGHT, Vector2(-160, -316), 102.0],
	DASH: [BOTTOM_RIGHT, Vector2(-46, -256), 92.0],
	POTION: [BOTTOM_RIGHT, Vector2(-272, -382), 88.0],
	SWAP: [BOTTOM_RIGHT, Vector2(-194, -406), 60.0],
	INTERACT: [BOTTOM_RIGHT, Vector2(-440, -206), 110.0],
	INVENTORY: [MIDDLE_LEFT, Vector2(44, -114), 72.0],
	MAP: [MIDDLE_LEFT, Vector2(44, -24), 72.0],
	PAUSE: [MIDDLE_LEFT, Vector2(44, 66), 72.0],
}
## Centres earlier versions used as defaults. A saved entry still sitting on one was never moved
## by the player (the editor stored it because its size or opacity changed), so it follows the
## current default instead of keeping a spot that now collides with a moved button.
const PREVIOUS_CENTERS := {
	MOVE: Vector2(118, -112),
	ATTACK: Vector2(-112, -108),
	&"charm_0": Vector2(-282, -44),
	&"charm_1": Vector2(-282, -148),
	&"charm_2": Vector2(-232, -244),
	SKILL: Vector2(-132, -286),
	DASH: Vector2(-40, -232),
	POTION: Vector2(-88, -372),
	SWAP: Vector2(-28, -322),
	INTERACT: Vector2(-196, -392),
	INVENTORY: Vector2(40, -78),
	MAP: Vector2(40, 0),
	PAUSE: Vector2(40, 78),
}
## Catalog keys naming each control in the editor.
const NAMES := {
	MOVE: "MOBILE_LAYOUT_STICK",
	ATTACK: "MOBILE_ATTACK",
	&"charm_0": "MOBILE_CHARM_SLOT_1",
	&"charm_1": "MOBILE_CHARM_SLOT_2",
	&"charm_2": "MOBILE_CHARM_SLOT_3",
	SKILL: "MOBILE_SECONDARY_ATTACK",
	DASH: "MOBILE_DASH",
	POTION: "MOBILE_POTION",
	SWAP: "MOBILE_SWAP_POTION",
	INTERACT: "MOBILE_INTERACT",
	INVENTORY: "Inventory",
	MAP: "MOBILE_MAP",
	PAUSE: "MOBILE_PAUSE",
}


## A control with its frame and fixed icon; the overlay fills in the changing icons.
static func create(id: StringName) -> Control:
	if id == MOVE:
		var stick := MOBILE_JOYSTICK.new() as Control
		stick.name = "MoveJoystick"
		stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return stick
	var button := MOBILE_BUTTON.new() as MOBILE_BUTTON
	button.name = id
	button.frame = UTILITY_FRAME
	if id in [ATTACK, SKILL, DASH] or id in CHARM_IDS:
		button.frame = SKILL_FRAME
	match id:
		ATTACK:
			button.icon = ATTACK_ICON
		DASH:
			button.icon = DASH_ICON
		INTERACT:
			button.icon = INTERACT_ICON
		INVENTORY:
			button.icon = BAG_ICON
			button.icon_scale = BAG_ICON_SCALE
		MAP:
			button.icon = MAP_ICON
		PAUSE:
			button.icon = PAUSE_ICON
	if id in CHARM_IDS:
		button.icon_scale = CHARM_ICON_SCALE
	return button


static func default_entry(id: StringName) -> Dictionary:
	return {center = DEFAULTS[id][1], scale = 1.0, opacity = 1.0}


## The default entry overlaid with whatever valid values the player saved.
static func entry(preferences: Node, id: StringName) -> Dictionary:
	var result := default_entry(id)
	var saved: Variant = preferences.touch_layout.get(id, {})
	var stored: Dictionary = saved if saved is Dictionary else {}
	if stored.get("center") is Vector2 and stored.center != PREVIOUS_CENTERS[id]:
		result.center = stored.center
	if stored.get("scale") is float:
		result.scale = clampf(stored.scale, SCALE_RANGE.x, SCALE_RANGE.y)
	if stored.get("opacity") is float:
		result.opacity = clampf(stored.opacity, OPACITY_RANGE.x, OPACITY_RANGE.y)
	return result


## Places `control` inside a safe area of size `area`, never past its edges.
static func apply(control: Control, id: StringName, values: Dictionary, area: Vector2) -> void:
	var anchor: Vector2 = DEFAULTS[id][0]
	var diameter: float = DEFAULTS[id][2] * values.scale
	var half := Vector2.ONE * diameter * 0.5
	var center: Vector2 = (anchor * area + values.center).clamp(half, area - half)
	control.position = center - half
	control.size = half * 2.0
	control.modulate.a = values.opacity


## The part of the viewport free of notches and rounded corners, minus a margin.
static func safe_bounds(node: Node) -> Rect2:
	var bounds := node.get_viewport().get_visible_rect()
	if TOUCH_UI.is_native():
		var screen_to_viewport := node.get_window().get_screen_transform().affine_inverse()
		var safe := screen_to_viewport * Rect2(DisplayServer.get_display_safe_area())
		if bounds.intersects(safe):
			bounds = bounds.intersection(safe)
	return bounds.grow(-EDGE_MARGIN_PIXELS)
