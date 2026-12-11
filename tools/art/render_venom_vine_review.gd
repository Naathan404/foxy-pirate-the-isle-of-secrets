extends SceneTree
## Render the actual vine scenes and AnimationLibrary at the gameplay camera angle.
## Run with a real renderer: godot --path . -s tools/art/render_venom_vine_review.gd

const OUTPUT_DIR := "res://output/imagegen/misty_venom_vine/"
const IMAGE_SIZE := Vector2i(960, 640)
const REGULAR_SCENE := preload("res://gameplay/enemies/venom_vine/venom_vine.tscn")
const ELITE_SCENE := preload("res://gameplay/enemies/venom_vine/elite_venom_vine.tscn")
const DIRECTIONS := ["down", "right", "left", "up"]
const ACTIONS := [
	"idle", "charge", "shoot", "recover", "hit", "death", "thorn_charge", "thorn_strike"
]
const SWAMP_GROUND := preload(
	"res://assets/sprites/biomes/misty_swamp/ground/rooms/misty_swamp_room_00_ground.png"
)

var _output_dir := OUTPUT_DIR


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		_output_dir = arguments[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_output_dir)
	var viewport := SubViewport.new()
	viewport.size = IMAGE_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("#22372b")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color.WHITE
	settings.ambient_light_energy = 0.8
	environment.environment = settings
	stage.add_child(environment)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.0, 40.0)
	floor_mesh.mesh = plane
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color.WHITE
	sand.albedo_texture = SWAMP_GROUND
	sand.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_mesh.material_override = sand
	stage.add_child(floor_mesh)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.5
	stage.add_child(camera)
	camera.position = Vector3(0.0, 9.0, 10.0)
	camera.look_at(Vector3(0.0, 1.0, 0.0))
	camera.current = true
	var regular := REGULAR_SCENE.instantiate() as VenomVine
	var elite := ELITE_SCENE.instantiate() as EliteVenomVine
	stage.add_child(regular)
	stage.add_child(elite)
	regular.position.x = -2.3
	elite.position.x = 2.3
	await process_frame
	regular.process_mode = Node.PROCESS_MODE_DISABLED
	elite.process_mode = Node.PROCESS_MODE_DISABLED
	regular.position.y = 0.0
	elite.position.y = 0.0
	for vine: VenomVine in [regular, elite]:
		vine.visual.sprite.material_overlay = null
		# Ignore combat light/spores here so silhouette and edge defects stay visible.
		for child in vine.get_children():
			if child is GPUParticles3D or child is Light3D:
				child.queue_free()
		var feedback := vine.get_node_or_null("EliteFeedback") as Node3D
		if feedback != null:
			feedback.visible = false
	var review_clips: Array[StringName] = [&"dormant_sway", &"wake", &"retract"]
	for action: String in ACTIONS:
		for direction: String in DIRECTIONS:
			review_clips.append(StringName(action + "_" + direction))
	for clip: StringName in review_clips:
		for vine: VenomVine in [regular, elite]:
			vine.set_sprite_sheet_mode(clip in [&"dormant_sway", &"wake", &"retract"])
			vine.visual.play_animation(clip, true)
			vine.visual.animation_player.advance(0.0)
		var sample_time := 0.2 if String(clip).begins_with("death_") else 0.04
		for vine: VenomVine in [regular, elite]:
			vine.visual.animation_player.advance(sample_time)
			if not _verify_clip(vine, clip):
				quit(1)
				return
		await _capture(viewport, String(clip))
	for frame_index in VenomVine.BURROW_FRAME_COUNT:
		regular._show_burrow_frame(frame_index)
		elite._show_burrow_frame(frame_index)
		for vine: VenomVine in [regular, elite]:
			if not _verify_clip(vine, &"RESET"):
				quit(1)
				return
		await _capture(viewport, "burrow_%02d" % frame_index)
	print(
		(
			"Vine review: rendered %d clips and %d burrow frames"
			% [
				review_clips.size(),
				VenomVine.BURROW_FRAME_COUNT,
			]
		)
	)
	quit(0)


func _capture(viewport: SubViewport, file_name: String) -> void:
	for frame in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	var error := image.save_png(_output_dir + "godot_" + file_name + ".png")
	if error != OK:
		push_error("Could not save vine review: " + error_string(error))
		quit(1)


func _verify_clip(vine: VenomVine, clip: StringName) -> bool:
	var sprite := vine.visual.sprite
	var frame_count := sprite.hframes * sprite.vframes
	var animation := vine.visual.animation_player.get_animation(clip)
	for track_index in animation.get_track_count():
		if animation.track_get_path(track_index) != NodePath("Sprite3D:frame"):
			continue
		for key_index in animation.track_get_key_count(track_index):
			var frame_index := int(animation.track_get_key_value(track_index, key_index))
			if frame_index < 0 or frame_index >= frame_count:
				push_error("Vine atlas frame outside grid: %s / %d" % [clip, frame_index])
				return false
	var cell_size := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
	var root_pixel := Vector2(128.0, 248.0)
	var pivot := Vector2(
		root_pixel.x - cell_size.x * 0.5 + sprite.offset.x,
		cell_size.y * 0.5 - root_pixel.y + sprite.offset.y
	)
	if not pivot.is_zero_approx():
		push_error("Vine artwork root is not at the scene pivot: " + str(pivot))
		return false
	return true
