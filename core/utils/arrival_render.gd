extends RefCounted
## Draws a room that was just entered while the screen is still covered, so that its uploads and
## shader setup are over when the cover lifts.
##
## Nobody sees these draws. They are made back to back instead of one for each refresh of the
## display, which used to be most of the time between two rooms. A visible loading chart still
## gets a frame often enough to keep moving.

## Longest time a visible chart waits for its next frame, unless a single draw takes longer.
const CHART_INTERVAL_MSEC := 33
## A black cover has nothing to move, but the system still needs to hear from the game.
const BLACK_INTERVAL_MSEC := 200
## How far one unseen draw moves particles on.
const FRAME_STEP_SECONDS := 1.0 / 60.0
## The first frames after play resumes can still upload something. They stay covered until
## `SETTLE_TICKS` physics ticks have run and `SETTLE_QUICK_FRAMES` frames in a row came quickly.
const SETTLE_TICKS := 2
const SETTLE_QUICK_FRAMES := 2
const SETTLE_MAX_FRAMES := 6
const QUICK_FRAME_MSEC := 20.0
## Whatever a slow device has not linked by then appears a moment after the cover lifts.
const MAX_SHADER_WAIT_SECONDS := 30.0
## The first frame of a scene asks for its shaders; the count is right in the frame after it.
const FRAMES_UNTIL_COUNTED := 2
const HEADLESS_DISPLAY := "headless"

var _tree: SceneTree
var _chart: VoyageLoadingScreen
var _presented_msec := 0
## What `start_rush()` switched off.
var _vsync_mode := DisplayServer.VSYNC_ENABLED
var _frame_limit := 0
var _is_rushing := false


func _init(tree: SceneTree, chart: VoyageLoadingScreen) -> void:
	_tree = tree
	_chart = chart


static func is_drawing() -> bool:
	return DisplayServer.get_name() != HEADLESS_DISPLAY


func is_chart_visible() -> bool:
	return _chart.visible


## From here to `end_rush()` an update of the cover leaves out the room behind it and waits
## neither for the display nor for the frame limit. Only a browser keeps its own pace.
func start_rush() -> void:
	if _is_rushing or not is_drawing():
		return
	_is_rushing = true
	_tree.root.disable_3d = true
	if OS.has_feature("web"):
		return
	_vsync_mode = DisplayServer.window_get_vsync_mode()
	_frame_limit = Engine.max_fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0


func end_rush() -> void:
	_tree.root.disable_3d = false
	if not _is_rushing:
		return
	_is_rushing = false
	if OS.has_feature("web"):
		return
	DisplayServer.window_set_vsync_mode(_vsync_mode)
	Engine.max_fps = _frame_limit


## How much of the work between the arrival of the room and play is done, from 0 to 1.
func report_progress(ratio: float) -> void:
	_chart.report_preparation(ratio)


## Draws the 3D world once without showing it. Changes made to nodes just before are included if
## they reach the renderer at once, as visibility, layers and materials do; transforms need a
## presented frame first. The 2D layers, which take as long as the world, are drawn only
## `with_overlays`; a 2D item also needs a presented frame after it was made visible.
func draw(with_overlays := false) -> void:
	if not is_drawing():
		return
	var viewport := _tree.root.get_viewport_rid()
	_tree.root.disable_3d = false
	RenderingServer.viewport_set_disable_2d(viewport, not with_overlays)
	RenderingServer.force_draw(false, FRAME_STEP_SECONDS)
	RenderingServer.viewport_set_disable_2d(viewport, false)
	_tree.root.disable_3d = _is_rushing
	await keep_moving()


## Updates the cover if its last frame is too long ago. For the pauses in long work that draws
## nothing itself.
func keep_moving() -> void:
	var interval := CHART_INTERVAL_MSEC if _chart.visible else BLACK_INTERVAL_MSEC
	if is_drawing() and Time.get_ticks_msec() - _presented_msec >= interval:
		await present()


## Lets whole frames through: nodes process, then the screen, still covered, is updated.
func present(frame_count: int = 1) -> void:
	if is_drawing():
		for frame in frame_count:
			await RenderingServer.frame_post_draw
	# Go on in a fresh tick, so that a tween started next does not take the wait as its first step.
	await _tree.process_frame
	_presented_msec = Time.get_ticks_msec()


## How many shader programs the draws so far still wait for. On the Web, the game's own engine
## build links them in the background and leaves out whatever needs one, instead of freezing.
## Elsewhere a program is ready as soon as it is first drawn, so this is always 0.
static func get_pending_shader_count() -> int:
	return RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW
	)


## For scenes that open without the loading chart: waits until everything drawn so far has its
## shader, but no longer than `max_seconds`.
static func wait_until_drawable(tree: SceneTree, max_seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + int(max_seconds * 1000.0)
	for frame in FRAMES_UNTIL_COUNTED:
		await tree.process_frame
	while get_pending_shader_count() > 0 and Time.get_ticks_msec() < deadline:
		await tree.process_frame


## Keeps things from popping in after the cover lifts. A wait that goes on past `chart_msec` on
## the engine's clock brings up the chart.
func wait_for_shaders(chart_msec: int) -> void:
	var deadline := Time.get_ticks_msec() + int(MAX_SHADER_WAIT_SECONDS * 1000.0)
	while get_pending_shader_count() > 0 and Time.get_ticks_msec() < deadline:
		if Time.get_ticks_msec() >= chart_msec:
			_chart.reveal()
		await present()


## Plays the first frames of the room behind the cover.
func settle() -> void:
	if not is_drawing():
		await present()
		return
	var first_tick := Engine.get_physics_frames()
	var quick_frames := 0
	for frame in SETTLE_MAX_FRAMES:
		var started := Time.get_ticks_usec()
		await present()
		var msec := (Time.get_ticks_usec() - started) / 1000.0
		quick_frames = quick_frames + 1 if msec <= QUICK_FRAME_MSEC else 0
		if (
			quick_frames >= SETTLE_QUICK_FRAMES
			and Engine.get_physics_frames() - first_tick >= SETTLE_TICKS
		):
			return
