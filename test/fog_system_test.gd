extends SceneTree

const AMBIENT_FOG_SCENE := preload("res://world/gimmick/fog/ambient_fog_cloud.tscn")
const DENSE_FOG_SCENE := preload("res://world/gimmick/fog/dense_fog_zone.tscn")
const FOG_TEST_SCENE := preload("res://world/tests/fog_test.tscn")

var _failures := 0


class TestPlayer:
	extends Player

	func _ready() -> void:
		pass

	func _exit_tree() -> void:
		pass

	func _physics_process(_delta: float) -> void:
		pass


func _initialize() -> void:
	call_deferred("_run_tests")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)


func _run_tests() -> void:
	await _test_ambient_fog_type_1()
	await _test_dense_fog_type_2()
	await _test_fog_test_room_scene()
	print("Fog system tests: ", "passed" if _failures == 0 else "failed")
	quit(0 if _failures == 0 else 1)


func _create_test_player() -> TestPlayer:
	var player := TestPlayer.new()
	var visual := PlayerVisual.new()
	visual.name = "Visual"
	visual.process_mode = Node.PROCESS_MODE_DISABLED
	player.add_child(visual)
	var fsm := Fsm.new()
	fsm.name = "FSM"
	player.add_child(fsm)
	return player


func _test_ambient_fog_type_1() -> void:
	var cloud := AMBIENT_FOG_SCENE.instantiate() as AmbientFogCloud
	_check(cloud != null, "AmbientFogCloud scene must instantiate")
	_check(cloud is Node3D, "Type 1 fog uses localized 3D world nodes instead of CanvasLayer")
	root.add_child(cloud)
	await process_frame
	cloud.set_process(false)

	_check(
		cloud.get_cloud_count() == cloud.cloud_count, "Type 1 spawns configured local world clouds"
	)
	var first_mesh := cloud.get_node_or_null("WorldClouds/Cloud_00/CloudMesh") as MeshInstance3D
	_check(first_mesh != null, "Type 1 builds WorldClouds/Cloud_00/CloudMesh")
	var cloud_mat: ShaderMaterial = null
	if first_mesh != null and first_mesh.mesh is PlaneMesh:
		cloud_mat = (first_mesh.mesh as PlaneMesh).material as ShaderMaterial
	_check(cloud_mat != null, "Type 1 cloud mesh owns ShaderMaterial")
	var first_motes := cloud.get_node_or_null("WorldClouds/Cloud_00/CloudMotes") as GPUParticles3D
	_check(first_motes != null, "Type 1 cloud builds local CloudMotes particles")

	var screen_veil := cloud.get_screen_veil_layer()
	_check(
		screen_veil != null and screen_veil.layer == -1 and screen_veil.visible,
		"Type 1 also adds ScreenFogVeil CanvasLayer at layer -1 behind vignettes and HUD"
	)
	var haze_rect := screen_veil.get_node_or_null("HazeVeil") as ColorRect if screen_veil else null
	var haze_mat := haze_rect.material as ShaderMaterial if haze_rect != null else null
	_check(
		(
			haze_rect != null
			and haze_rect.mouse_filter == Control.MOUSE_FILTER_IGNORE
			and haze_mat != null
		),
		"Type 1 ScreenFogVeil owns non-blocking HazeVeil ShaderMaterial"
	)
	_check(
		cloud.get_cloud_min_altitude() >= 10.0,
		"Type 1 high clouds hover >= 10m so neither Foxy nor tall OakTree sprites are touched"
	)

	cloud.set_fog_density(1.55)
	_check(
		is_equal_approx(cloud.get_fog_density(), 1.55),
		"Type 1 fog_density thickness property updates cleanly"
	)
	if cloud_mat != null:
		_check(
			is_equal_approx(float(cloud_mat.get_shader_parameter("fog_density")), 1.55),
			"Type 1 cloud shader receives custom fog_density thickness"
		)
	if haze_mat != null:
		_check(
			is_equal_approx(float(haze_mat.get_shader_parameter("fog_density")), 1.55),
			"Type 1 screen veil shader also receives fog_density thickness"
		)

	_check(cloud.drift_velocity_mps.length() < 0.6, "Type 1 high clouds drift calmly")
	_check(cloud.morph_speed <= 0.12, "Type 1 high clouds morph gently")
	_check(cloud.get_cloud_size().x >= 10.0, "Type 1 high clouds use larger base footprint")
	var base_mesh_width := (first_mesh.mesh as PlaneMesh).size.x if first_mesh != null else 0.0
	cloud.set_cloud_scale(1.5)
	_check(
		(
			is_equal_approx(cloud.get_cloud_scale(), 1.5)
			and first_mesh != null
			and is_equal_approx((first_mesh.mesh as PlaneMesh).size.x, base_mesh_width * 1.5)
		),
		"Type 1 cloud_scale resizes cloud footprint immediately"
	)
	cloud.set_cloud_size(Vector2(18.0, 12.0))
	_check(
		cloud.get_cloud_size().is_equal_approx(Vector2(18.0, 12.0)),
		"Type 1 set_cloud_size updates cloud_size cleanly"
	)
	cloud.set_cloud_scale(1.0)
	cloud.set_cloud_size(Vector2(10.5, 7.2))

	cloud._process(0.5)
	var pos_after_half := cloud.get_cloud_local_position(0)
	cloud._process(4.0)
	var pos_after_drift := cloud.get_cloud_local_position(0)
	_check(
		not pos_after_half.is_equal_approx(pos_after_drift),
		"Type 1 local clouds fly smoothly across the 3D world over time"
	)
	if haze_mat != null:
		_check(
			not Vector2(haze_mat.get_shader_parameter("drift_offset")).is_equal_approx(
				Vector2.ZERO
			),
			"Type 1 screen veil drifts subtly over time"
		)

	cloud._process(120.0)
	_check(cloud.visible and cloud.enabled, "Type 1 clouds never dissipate over long runs")
	if cloud_mat != null:
		_check(
			float(cloud_mat.get_shader_parameter("fog_density")) > 0.0,
			"Type 1 cloud density stays active after long duration"
		)

	cloud.set_screen_veil_enabled(false)
	_check(screen_veil != null and not screen_veil.visible, "Screen veil can toggle off")
	cloud.set_screen_veil_enabled(true)
	_check(screen_veil != null and screen_veil.visible, "Screen veil toggles back on")

	cloud.set_enabled(false)
	_check(
		not cloud.visible and (screen_veil == null or not screen_veil.visible),
		"set_enabled(false) hides both high clouds and screen veil"
	)
	cloud.set_enabled(true)
	_check(
		cloud.visible and (screen_veil == null or screen_veil.visible),
		"set_enabled(true) restores both high clouds and screen veil"
	)

	cloud.queue_free()
	await process_frame


func _test_dense_fog_type_2() -> void:
	var player := _create_test_player()
	player.position = Vector3(0.0, 0.0, 16.0)
	root.add_child(player)

	var zone := DENSE_FOG_SCENE.instantiate() as DenseFogZone
	_check(
		(
			is_equal_approx(zone.reveal_radius_meters, 1.5)
			and is_equal_approx(zone.reveal_softness_meters, 2.6)
			and is_equal_approx(zone.body_clear_radius_meters, 0.65)
		),
		"DenseFogZone uses compact core with wide soft blurry rim around player"
	)
	_check(
		(
			zone.fog_clear_speed < 1.5
			and zone.fog_regrow_speed > 1.5
			and zone.churn_speed <= 0.12
			and zone.puff_sway_amplitude <= 0.22
		),
		"DenseFogZone defaults keep motion calm while balancing slower clearing and faster regrow"
	)
	zone.size = Vector2(20.0, 16.0)
	zone.fog_height = 3.2
	zone.edge_softness = 2.6
	zone.player = player
	root.add_child(zone)
	await process_frame
	zone.set_process(false)

	var signal_counts := {"entered": 0, "exited": 0}
	zone.player_entered.connect(func(_node: Node3D) -> void: signal_counts["entered"] += 1)
	zone.player_exited.connect(func(_node: Node3D) -> void: signal_counts["exited"] += 1)

	_check(not zone.is_player_inside(), "Player far outside starts outside zone")
	_check(not zone.is_player_clearing(), "Player far outside does not clear zone yet")
	_check(is_zero_approx(zone.get_reveal_amount()), "Reveal meter starts at 0 far outside")
	_check(zone.contains_world_point(Vector3(0.0, 1.0, 0.0)), "Zone contains interior point")
	_check(
		not zone.is_point_revealed(Vector3(0.0, 1.0, 0.0)),
		"Interior object is hidden before player approaches"
	)
	_check(
		zone.is_point_revealed(Vector3(0.0, 1.0, 16.0)),
		"Exterior object outside bounds is never hidden"
	)

	var first_slice := zone.get_node_or_null("FogCanopyRoot/CanopySlice_00") as MeshInstance3D
	_check(first_slice != null, "CanopySlice_00 exists")
	if first_slice != null and first_slice.mesh is PlaneMesh:
		var mat := (first_slice.mesh as PlaneMesh).material as ShaderMaterial
		_check(
			(
				mat != null
				and Vector2(mat.get_shader_parameter("zone_size")).is_equal_approx(
					Vector2(20.0, 16.0)
				)
				and mat.get_shader_parameter("fog_field_texture") != null
				and is_equal_approx(
					float(mat.get_shader_parameter("cleared_residual_opacity")), 0.22
				)
			),
			"Canopy shader receives resized zone_size, fog_field_texture, and residual mist veil"
		)
		zone.cleared_residual_opacity = 0.34
		_check(
			(
				mat != null
				and is_equal_approx(
					float(mat.get_shader_parameter("cleared_residual_opacity")), 0.34
				)
			),
			"Changing cleared_residual_opacity updates shader immediately"
		)
		zone.cleared_residual_opacity = 0.22

	# Approaching from outside the collider (z = 9.2 vs z_border = 8.0) dissolves perimeter fog.
	player.position = Vector3(0.0, 0.0, 9.2)
	for _i in range(20):
		zone._process(0.1)
	_check(not zone.is_player_inside(), "Player outside border does not trigger inside signal")
	_check(zone.is_player_clearing(), "Approaching player clears fog even outside collider")
	_check(
		zone.get_fog_density_at_world_point(Vector3(0.0, 1.0, 7.8)) < 0.45,
		"Edge fog inside zone dissolves before player crosses collider boundary"
	)
	_check(
		zone.get_fog_density_at_world_point(Vector3(0.0, 1.0, 0.0)) > 0.9,
		"Deep interior remains opaque while player is outside edge"
	)

	# Stepping deep into fog dissolves outward from player's body core wave-by-wave.
	player.position = Vector3(-4.0, 0.0, -2.0)
	zone._process(0.12)
	var early_core := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var early_mid_ring := zone.get_fog_density_at_world_point(Vector3(-2.7, 1.0, -2.0))
	_check(
		early_core < 0.72 and early_mid_ring > 0.78 and early_core + 0.15 < early_mid_ring,
		"Clearing expands gradually outward from player core rather than popping a full circle"
	)

	for _i in range(22):
		zone._process(0.1)
	_check(zone.is_player_inside(), "Player inside zone is detected")
	_check(signal_counts["entered"] == 1, "player_entered fires once on entry")
	_check(
		(
			zone.is_point_revealed(Vector3(-4.0, 1.0, -2.0))
			and zone.is_point_revealed(Vector3(-2.7, 1.0, -2.0))
		),
		"Nearby points dissolve clear after wave finishes expanding"
	)
	_check(
		not zone.is_point_revealed(Vector3(-0.2, 1.0, -2.0)),
		"Smaller close-range pocket keeps objects at 3.8m hidden"
	)

	var d_center := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var d_inner := zone.get_fog_density_at_world_point(Vector3(-3.1, 1.0, -2.0))
	var d_mid := zone.get_fog_density_at_world_point(Vector3(-2.5, 1.0, -2.0))
	var d_outer := zone.get_fog_density_at_world_point(Vector3(-1.4, 1.0, -2.0))
	var d_deep := zone.get_fog_density_at_world_point(Vector3(-0.2, 1.0, -2.0))
	_check(
		(
			d_center + 0.05 < d_inner
			and d_inner + 0.05 < d_mid
			and d_mid + 0.10 < d_outer
			and d_outer + 0.10 < d_deep
		),
		"Fog density rises continuously outward from player position to clearing boundary"
	)

	# Leaving pocket behind: center only receives faint nearby slope while thick boundary surges in.
	var center_a_before := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var north_fringe_before := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -4.5))
	player.position = Vector3(5.5, 0.0, -2.0)
	for _i in range(4):
		zone._process(0.1)
	var center_a_short := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var north_fringe_short := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -4.5))
	var center_delta := center_a_short - center_a_before
	var fringe_delta := north_fringe_short - north_fringe_before
	_check(
		center_a_short < 0.18 and center_a_short < north_fringe_short - 0.35,
		"Pocket center stays light while thicker mist creeps inward from outer boundary"
	)
	_check(
		fringe_delta > center_delta + 0.05,
		"Fog creeps inward fastest along boundary bordering dense existing fog"
	)

	for _i in range(35):
		zone._process(0.1)
	_check(
		zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0)) > 0.85,
		"Cleared wake closes rapidly once neighboring fog finishes creeping inward"
	)

	# Adjacent zone sharing: approaching boundary between zones opens nearby fog seamlessly.
	var adjacent := DENSE_FOG_SCENE.instantiate() as DenseFogZone
	adjacent.size = Vector2(8.0, 8.0)
	adjacent.position = Vector3(14.5, 0.0, 0.0)
	adjacent.player = player
	root.add_child(adjacent)
	await process_frame
	adjacent.set_process(false)

	player.position = Vector3(9.2, 0.0, 0.0)
	for _i in range(20):
		zone._process(0.1)
		adjacent._process(0.1)
	_check(zone.is_player_inside(), "Player remains inside primary zone near boundary")
	_check(not adjacent.is_player_inside(), "Player has not stepped into adjacent zone")
	_check(
		(
			adjacent.is_player_clearing()
			and adjacent.get_fog_density_at_world_point(Vector3(10.7, 1.0, 0.0)) < 0.45
		),
		"Adjacent zone naturally begins clearing before player crosses boundary"
	)

	player.position = Vector3(0.0, 0.0, 22.0)
	for _i in range(5):
		zone._process(0.1)
		adjacent._process(0.1)
	_check(not zone.is_player_inside(), "Player exited zone cleanly")
	_check(signal_counts["exited"] == 1, "player_exited fires once on exit")
	_check(not zone.is_player_clearing(), "Clearing stops once far outside zone")

	# Rotated bounds check.
	zone.rotation.y = PI * 0.5
	zone.set_fog_size(Vector2(16.0, 6.0))
	await process_frame
	_check(
		zone.contains_world_point(Vector3(0.0, 1.0, 7.0)),
		"Rotated DenseFogZone evaluates containment in local space"
	)
	_check(
		not zone.contains_world_point(Vector3(7.0, 1.0, 0.0)),
		"Rotated DenseFogZone excludes swapped short axis outside bounds"
	)

	# Empty-interior check: center stays < 0.02 when neighbors within 2m are below source threshold.
	var wide := DENSE_FOG_SCENE.instantiate() as DenseFogZone
	wide.size = Vector2(20.0, 16.0)
	wide.reveal_radius_meters = 8.0
	wide.fog_clear_speed = 4.0
	wide.player = player
	root.add_child(wide)
	await process_frame
	wide.set_process(false)
	player.position = Vector3(0.0, 0.0, 0.0)
	for _i in range(15):
		wide._process(0.1)
	player.position = Vector3(0.0, 0.0, 28.0)
	for _i in range(5):
		wide._process(0.1)
	_check(
		wide.get_fog_density_at_world_point(Vector3(0.0, 1.0, 0.0)) < 0.02,
		"Empty cleared interior never thickens spontaneously without nearby fog"
	)
	wide.queue_free()

	adjacent.queue_free()
	zone.queue_free()
	player.queue_free()
	await process_frame


func _test_fog_test_room_scene() -> void:
	var room := FOG_TEST_SCENE.instantiate()
	_check(room != null, "fog_test.tscn instantiates cleanly")
	root.add_child(room)
	await process_frame
	_check(room.get_node_or_null("AmbientFogCloud") is AmbientFogCloud, "Room owns Type 1 fog")
	_check(room.get_node_or_null("DenseFogZone_West") is DenseFogZone, "Room owns West Type 2 fog")
	_check(room.get_node_or_null("DenseFogZone_East") is DenseFogZone, "Room owns East Type 2 fog")
	room.queue_free()
	await process_frame
