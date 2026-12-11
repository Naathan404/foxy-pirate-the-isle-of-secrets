extends SceneTree
## Review the actual foliage scenes, including their materials and root offsets.

const OUTPUT := "res://output/imagegen/misty_swamp_foliage/"
const SCENE_DIR := "res://world/biomes/misty_swamp/objects/"
const SCENES := [
	"melaleuca_tree_02",
	"mangrove_tree",
	"avicennia_tree",
	"lumnitzera_tree",
	"sonneratia_tree",
	"swamp_fern",
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1800, 1000)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("#303c31")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color.WHITE
	settings.ambient_light_energy = 0.95
	environment.environment = settings
	stage.add_child(environment)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(36, 24)
	floor_mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(
		"res://assets/sprites/biomes/misty_swamp/ground/rooms/misty_swamp_room_00_ground.png"
	)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_mesh.material_override = material
	stage.add_child(floor_mesh)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 28.0
	stage.add_child(camera)
	camera.position = Vector3(0, 18, 24)
	camera.look_at(Vector3(0, 2, 0))
	camera.current = true
	for index in SCENES.size():
		var packed := load(SCENE_DIR + SCENES[index] + ".tscn") as PackedScene
		var prop := packed.instantiate() as Node3D
		stage.add_child(prop)
		prop.position = Vector3((index - 2) * 5.0, 0, 0)
		if index == 5:
			prop.position = Vector3(0, 0, 5)
		await process_frame
		prop.process_mode = Node.PROCESS_MODE_DISABLED
		var marker := MeshInstance3D.new()
		var disk := CylinderMesh.new()
		disk.top_radius = 0.16
		disk.bottom_radius = 0.16
		disk.height = 0.015
		marker.mesh = disk
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color("#eea851")
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		marker.material_override = ink
		marker.position = prop.position + Vector3(0, 0.02, 0)
		stage.add_child(marker)
	for frame in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var error := viewport.get_texture().get_image().save_png(OUTPUT + "godot_review.png")
	print("Foliage scene review: ", error_string(error))
	quit(0 if error == OK else 1)
