extends SceneTree

const AMBIENT_FOG_SCENE := preload("res://world/gimmick/fog/ambient_fog_cloud.tscn")
const DENSE_FOG_SCENE := preload("res://world/gimmick/fog/dense_fog_zone.tscn")
const FOG_TEST_SCENE := preload("res://world/tests/fog_test.tscn")
const LUMINOUS_BLOOM_SCENE := preload("res://world/gimmick/swamp_flora/luminous_bloom.tscn")
const GALE_BULB_SCENE := preload("res://world/gimmick/swamp_flora/gale_bulb.tscn")
const MIRE_SPORE_POD_SCENE := preload("res://world/gimmick/swamp_flora/mire_spore_pod.tscn")
const MUD_ZONE_SCENE := preload("res://world/gimmick/mud/mud_zone.tscn")
const SILAS_CATALOG: MerchantCatalog = preload("res://data/merchants/silas_catalog.tres")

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
	await _test_swamp_flora_system()
	await _test_mud_zone_system()
	await _test_fog_test_room_scene()
	print("Fog system tests: ", "passed" if _failures == 0 else "failed")
	quit(0 if _failures == 0 else 1)


func _create_test_player() -> TestPlayer:
	var player := TestPlayer.new()
	player.add_to_group("player")
	var visual := PlayerVisual.new()
	visual.name = "Visual"
	visual.process_mode = Node.PROCESS_MODE_DISABLED
	player.add_child(visual)
	var fsm := Fsm.new()
	fsm.name = "FSM"
	player.add_child(fsm)
	return player


func _step_node(target_node: Node, ticks: int, step_dt: float = 0.1) -> void:
	for _tick in range(ticks):
		target_node._process(step_dt)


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
			and haze_rect.size.x > 100.0
			and haze_rect.size.y > 100.0
			and haze_rect.mouse_filter == Control.MOUSE_FILTER_IGNORE
			and haze_mat != null
		),
		"Type 1 ScreenFogVeil covers full viewport non-blockingly with ShaderMaterial"
	)
	_check(
		cloud.get_cloud_min_altitude() >= 10.0,
		"Type 1 high clouds hover >= 10m so neither Foxy nor tall OakTree sprites are touched"
	)
	_check(
		(
			cloud.screen_base_opacity >= 0.40
			and cloud.screen_edge_opacity >= 0.85
			and cloud.screen_center_clarity <= 0.25
			and cloud.screen_center_window_radius <= 0.14
			and cloud.base_cloud_opacity >= 0.65
		),
		"Type 1 uses a small misty center peek and gradual outer cloud veil"
	)

	cloud.set_fog_density(1.55)
	_check(is_equal_approx(cloud.get_fog_density(), 1.55), "fog_density updates cleanly")
	if cloud_mat != null:
		var c_d := float(cloud_mat.get_shader_parameter("fog_density"))
		_check(is_equal_approx(c_d, 1.55), "Cloud shader receives custom fog_density")
	if haze_mat != null:
		var h_d := float(haze_mat.get_shader_parameter("fog_density"))
		_check(is_equal_approx(h_d, 1.55), "Screen veil shader receives fog_density")

	_check(cloud.drift_velocity_mps.length() < 0.6, "Type 1 high clouds drift calmly")
	_check(cloud.morph_speed <= 0.12, "Type 1 high clouds morph gently")
	_check(cloud.get_cloud_size().x >= 10.0, "Type 1 high clouds use larger base footprint")
	var base_mesh_width := (first_mesh.mesh as PlaneMesh).size.x if first_mesh != null else 0.0
	cloud.set_cloud_scale(1.5)
	var scale_ok := (
		is_equal_approx(cloud.get_cloud_scale(), 1.5)
		and first_mesh != null
		and is_equal_approx((first_mesh.mesh as PlaneMesh).size.x, base_mesh_width * 1.5)
	)
	_check(scale_ok, "Type 1 cloud_scale resizes cloud footprint immediately")
	cloud.set_cloud_size(Vector2(18.0, 12.0))
	_check(cloud.get_cloud_size().is_equal_approx(Vector2(18.0, 12.0)), "set_cloud_size updates")
	cloud.set_cloud_scale(1.0)
	cloud.set_cloud_size(Vector2(10.5, 7.2))

	cloud._process(0.5)
	var pos_after_half := cloud.get_cloud_local_position(0)
	cloud._process(4.0)
	var pos_after_drift := cloud.get_cloud_local_position(0)
	_check(not pos_after_half.is_equal_approx(pos_after_drift), "Type 1 clouds fly smoothly")
	if haze_mat != null:
		var drift_off := Vector2(haze_mat.get_shader_parameter("drift_offset"))
		_check(not drift_off.is_equal_approx(Vector2.ZERO), "Type 1 screen veil drifts subtly")

	cloud._process(120.0)
	_check(cloud.visible and cloud.enabled, "Type 1 clouds never dissipate over long runs")
	if cloud_mat != null:
		var keep_d := float(cloud_mat.get_shader_parameter("fog_density"))
		_check(keep_d > 0.0, "Type 1 cloud density stays active after long duration")

	cloud.set_screen_veil_enabled(false)
	_check(screen_veil != null and not screen_veil.visible, "Screen veil can toggle off")
	cloud.set_screen_veil_enabled(true)
	_check(screen_veil != null and screen_veil.visible, "Screen veil toggles back on")

	cloud.set_enabled(false)
	_check(not cloud.visible and not screen_veil.visible, "set_enabled(false) hides both layers")
	cloud.set_enabled(true)
	_check(cloud.visible and screen_veil.visible, "set_enabled(true) restores both layers")

	var vision_player := _create_test_player()
	vision_player.position = Vector3(0.0, 0.0, 20.0)
	root.add_child(vision_player)
	cloud.set_player(vision_player)

	var gate_zone := DENSE_FOG_SCENE.instantiate() as DenseFogZone
	gate_zone.size = Vector2(8.0, 8.0)
	root.add_child(gate_zone)
	await process_frame

	_step_node(cloud, 2, 0.5)
	var outside_veil_ok := (
		cloud.blind_only_inside_fog_zone
		and is_equal_approx(cloud.get_veil_vision_multiplier(), cloud.outside_screen_veil_scale)
	)
	_check(outside_veil_ok, "Type 1 stays subtle outside fog zones")

	vision_player.position = Vector3(0.0, 0.0, 0.0)
	cloud._process(0.5)
	_check(
		cloud.get_blind_progress() > 0.05 and cloud.get_blind_progress() < 0.45,
		"Entering fog creeps blindness slowly inward instead of instant full flash"
	)
	_step_node(cloud, 6, 0.5)
	var blind_ok := (
		is_equal_approx(cloud.get_veil_vision_multiplier(), 1.0)
		and is_equal_approx(cloud.get_blind_progress(), 1.0)
		and haze_mat != null
		and is_equal_approx(float(haze_mat.get_shader_parameter("blind_progress")), 1.0)
		and float(haze_mat.get_shader_parameter("center_clear_radius")) <= 0.14
		and float(haze_mat.get_shader_parameter("center_clarity")) <= 0.25
	)
	_check(blind_ok, "Sustained exposure fills peripheral Type 1 fog around small misty center")
	_check(
		(
			cloud.blind_clear_out_speed > cloud.blind_creep_in_speed
			and cloud.blind_clear_out_speed < cloud.blind_creep_in_speed * 1.5
		),
		"Type 1 clear speed matches blinding pace, only slightly faster"
	)
	vision_player.apply_mist_vision(5.0)
	cloud._process(0.5)
	_check(cloud.get_veil_vision_multiplier() > 0.45, "Mist-Sight eases fog gradually without snap")
	_step_node(cloud, 3, 0.5)
	var mist_veil_ok := cloud.get_veil_vision_multiplier() <= cloud.mist_vision_veil_scale + 0.02
	var mist_cloud_ok := (
		cloud.get_cloud_vision_multiplier() <= cloud.mist_vision_cloud_scale + 0.02
		and cloud_mat != null
		and (
			float(cloud_mat.get_shader_parameter("base_cloud_opacity"))
			< cloud.base_cloud_opacity * 0.5
		)
	)
	_check(mist_veil_ok and mist_cloud_ok, "Mist-Sight reduces both veil and Type 1 high clouds")
	vision_player.mist_vision_remaining = 0.0
	_step_node(cloud, 6, 0.5)
	_check(
		(
			is_equal_approx(cloud.get_veil_vision_multiplier(), 1.0)
			and is_equal_approx(cloud.get_cloud_vision_multiplier(), 1.0)
		),
		"Expired Mist-Sight restores both Type 1 clouds and blinding veil"
	)
	vision_player.position = Vector3(0.0, 0.0, 20.0)
	cloud._process(0.45)
	_check(
		cloud.get_blind_progress() > 0.55 and cloud.get_blind_progress() < 0.85,
		"Walking outside fog zone eases screen fog out gradually without sudden snap"
	)
	_step_node(cloud, 4, 0.5)
	_check(
		(
			is_equal_approx(cloud.get_veil_vision_multiplier(), cloud.outside_screen_veil_scale)
			and cloud.get_blind_progress() <= 0.01
		),
		"Walking outside fog zone completes comfortable clear fade"
	)
	gate_zone.queue_free()
	vision_player.queue_free()

	cloud.queue_free()
	await process_frame


func _test_dense_fog_type_2() -> void:
	var player := _create_test_player()
	player.position = Vector3(0.0, 0.0, 16.0)
	root.add_child(player)

	var zone := DENSE_FOG_SCENE.instantiate() as DenseFogZone
	var zone_dims_ok := is_equal_approx(zone.reveal_radius_meters, 1.5)
	zone_dims_ok = zone_dims_ok and is_equal_approx(zone.reveal_softness_meters, 2.3)
	zone_dims_ok = zone_dims_ok and is_equal_approx(zone.passive_reveal_radius_meters, 0.35)
	zone_dims_ok = zone_dims_ok and is_equal_approx(zone.passive_core_min_density, 0.54)
	_check(zone_dims_ok, "DenseFogZone uses compact passive peek and Mist-Sight clearing")
	var motion_ok := zone.fog_clear_speed <= 0.95 and zone.fog_regrow_speed <= 1.2
	motion_ok = motion_ok and zone.churn_speed <= 0.12 and zone.puff_sway_amplitude <= 0.22
	_check(motion_ok, "DenseFogZone defaults keep clearing gradual and motion calm")
	zone.size = Vector2(20.0, 16.0)
	zone.fog_height = 3.2
	zone.edge_softness = 2.6
	zone.player = player
	root.add_child(zone)
	await process_frame
	zone.set_process(false)
	_check(zone.require_mist_vision, "DenseFogZone gates path clearing behind Mist-Sight")

	var signal_counts := {"entered": 0, "exited": 0}
	zone.player_entered.connect(func(_node: Node3D) -> void: signal_counts["entered"] += 1)
	zone.player_exited.connect(func(_node: Node3D) -> void: signal_counts["exited"] += 1)

	_check(not zone.is_player_inside(), "Player far outside starts outside zone")
	_check(not zone.is_player_clearing(), "Player far outside does not clear zone yet")
	_check(is_zero_approx(zone.get_reveal_amount()), "Reveal meter starts at 0 far outside")
	_check(zone.contains_world_point(Vector3(0.0, 1.0, 0.0)), "Zone contains interior point")
	var origin := Vector3(0.0, 1.0, 0.0)
	_check(not zone.is_point_revealed(origin), "Interior object hidden before approach")
	var outside := Vector3(0.0, 1.0, 16.0)
	_check(zone.is_point_revealed(outside), "Exterior object outside bounds is visible")

	var first_slice := zone.get_node_or_null("FogCanopyRoot/CanopySlice_00") as MeshInstance3D
	_check(first_slice != null, "CanopySlice_00 exists")
	if first_slice != null and first_slice.mesh is PlaneMesh:
		var mat := (first_slice.mesh as PlaneMesh).material as ShaderMaterial
		var ok := mat != null and mat.get_shader_parameter("fog_field_texture") != null
		if mat != null:
			var zs := Vector2(mat.get_shader_parameter("zone_size"))
			var res := float(mat.get_shader_parameter("cleared_residual_opacity"))
			ok = ok and zs.is_equal_approx(Vector2(20.0, 16.0)) and is_equal_approx(res, 0.20)
		_check(ok, "Canopy shader gets zone_size, fog_field_texture, and residual veil")
		zone.cleared_residual_opacity = 0.34
		if mat != null:
			var res_up := float(mat.get_shader_parameter("cleared_residual_opacity"))
			_check(is_equal_approx(res_up, 0.34), "cleared_residual_opacity updates shader")
		else:
			_check(false, "cleared_residual_opacity updates shader")
		zone.cleared_residual_opacity = 0.20

	# Entering without Mist-Sight keeps small misty center over Foxy and dense fog around.
	player.position = Vector3(0.0, 0.0, 9.2)
	_step_node(zone, 15)
	_check(not zone.is_player_clearing(), "No Mist-Sight keeps wide clear locked")
	var pt_dense := Vector3(0.0, 1.0, 5.0)
	_check(zone.get_fog_density_at_world_point(pt_dense) > 0.95, "Interior fog stays dense")

	player.position = Vector3(-4.0, 0.0, -2.0)
	_step_node(zone, 15)
	_check(zone.is_player_inside(), "Player inside without item still updates inside state")
	_check(signal_counts["entered"] == 1, "player_entered still fires without Mist-Sight")
	_check(not zone.is_player_clearing(), "Walking into fog without item keeps wide clear off")
	_check(is_zero_approx(zone.get_reveal_amount()), "Reveal meter stays 0 without Mist-Sight")
	var passive_center := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var passive_mid := zone.get_fog_density_at_world_point(Vector3(-3.1, 1.0, -2.0))
	var passive_outer := zone.get_fog_density_at_world_point(Vector3(-2.1, 1.0, -2.0))
	var passive_ok := (
		passive_center >= zone.passive_core_min_density - 0.03
		and passive_center < 0.68
		and passive_center + 0.05 < passive_mid
		and passive_outer > 0.90
	)
	_check(passive_ok, "Passive fog stays hazy on Foxy and thickens smoothly over small 1.9m reach")

	player.position = Vector3(0.0, 0.0, 16.0)
	_step_node(zone, 2)
	_check(signal_counts["exited"] == 1, "player_exited fires cleanly when leaving fog")
	signal_counts["entered"] = 0
	signal_counts["exited"] = 0

	# LuminousBloom Mist-Sight expands a compact cloud clearing smoothly without sharp edge cuts.
	player.apply_mist_vision(25.0)
	player.position = Vector3(0.0, 0.0, 9.2)
	_step_node(zone, 28)
	_check(not zone.is_player_inside(), "Player outside border does not trigger inside signal")
	_check(zone.is_player_clearing(), "Approaching player clears fog once Mist-Sight is active")
	_check(
		zone.get_fog_density_at_world_point(Vector3(0.0, 1.0, 7.8)) < 0.45,
		"Edge fog inside zone softens before player crosses collider boundary"
	)
	_check(
		zone.get_fog_density_at_world_point(Vector3(0.0, 1.0, 0.0)) > 0.9,
		"Deep interior remains opaque while player is outside edge"
	)

	# Stepping deep into fog dissolves gradually outward from player core wave-by-wave.
	player.position = Vector3(-4.0, 0.0, -2.0)
	zone._process(0.45)
	var early_core := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var early_mid_ring := zone.get_fog_density_at_world_point(Vector3(-2.2, 1.0, -2.0))
	_check(
		(
			early_core > 0.35
			and early_core < 0.78
			and early_mid_ring > 0.80
			and early_core + 0.12 < early_mid_ring
		),
		"Mist-Sight clears gradually over ~1.7 s rather than popping open fast"
	)

	_step_node(zone, 28)
	_check(zone.is_player_inside() and signal_counts["entered"] == 1, "Detects inside and enters")
	var revealed_ok := (
		zone.is_point_revealed(Vector3(-4.0, 1.0, -2.0))
		and zone.is_point_revealed(Vector3(-2.6, 1.0, -2.0))
		and not zone.is_point_revealed(Vector3(-0.2, 1.0, -2.0))
	)
	_check(revealed_ok, "Mist-Sight opens compact 1.4m pocket while distant 3.8m stays hidden")

	var d_center := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var d_inner := zone.get_fog_density_at_world_point(Vector3(-3.0, 1.0, -2.0))
	var d_mid := zone.get_fog_density_at_world_point(Vector3(-2.2, 1.0, -2.0))
	var d_outer := zone.get_fog_density_at_world_point(Vector3(-1.3, 1.0, -2.0))
	var d_deep := zone.get_fog_density_at_world_point(Vector3(-0.2, 1.0, -2.0))
	_check(
		d_center <= d_inner + 0.02 and d_inner + 0.05 < d_mid and d_mid + 0.10 < d_outer,
		"Fog density rises continuously outward from Mist-Sight core"
	)
	_check(d_outer + 0.10 < d_deep, "Outer density climbs toward clearing boundary")

	# Leaving pocket behind: center only receives faint nearby slope while thick boundary creeps in.
	var center_a_before := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var north_fringe_before := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -4.5))
	player.position = Vector3(5.5, 0.0, -2.0)
	_step_node(zone, 4)
	var center_a_short := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0))
	var north_fringe_short := zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -4.5))
	var center_delta := center_a_short - center_a_before
	var fringe_delta := north_fringe_short - north_fringe_before
	_check(
		center_a_short < 0.20 and center_a_short < north_fringe_short - 0.35,
		"Pocket center stays light while thicker mist creeps inward from outer boundary"
	)
	_check(
		fringe_delta > center_delta + 0.05,
		"Fog creeps inward fastest along boundary bordering dense existing fog"
	)

	_step_node(zone, 65)
	_check(
		zone.get_fog_density_at_world_point(Vector3(-4.0, 1.0, -2.0)) > 0.85,
		"Cleared wake closes cleanly once neighboring fog finishes creeping inward"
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
	_check(zone.is_player_inside() and not adjacent.is_player_inside(), "Inside main, outside adj")
	var adj_ok := (
		adjacent.is_player_clearing()
		and adjacent.get_fog_density_at_world_point(Vector3(10.7, 1.0, 0.0)) < 0.45
	)
	_check(adj_ok, "Adjacent zone begins clearing before crossing boundary")

	player.position = Vector3(0.0, 0.0, 22.0)
	for _i in range(5):
		zone._process(0.1)
		adjacent._process(0.1)
	_check(not zone.is_player_inside() and signal_counts["exited"] == 1, "Exits once cleanly")
	_check(not zone.is_player_clearing(), "Clearing stops once far outside zone")

	# Mist-Sight expiry while still inside fog returns to compact hazy passive center.
	player.position = Vector3(0.0, 0.0, 0.0)
	player.apply_mist_vision(10.0)
	_step_node(zone, 24)
	_check(zone.is_point_revealed(Vector3(0.0, 1.0, 0.0)), "Mist-Sight opens interior pocket")
	player.mist_vision_remaining = 0.0
	_step_node(zone, 72)
	_check(not zone.is_player_clearing(), "Clearing stops once Mist-Sight expires")
	var expired_core := zone.get_fog_density_at_world_point(Vector3(0.0, 1.0, 0.0))
	var expired_outer := zone.get_fog_density_at_world_point(Vector3(2.0, 1.0, 0.0))
	var expired_ok := (
		expired_core >= zone.passive_core_min_density - 0.03
		and expired_core < 0.68
		and expired_outer > 0.90
	)
	_check(expired_ok, "Expired Mist-Sight returns to compact hazy passive center")

	# Rotated bounds check.
	zone.rotation.y = PI * 0.5
	zone.set_fog_size(Vector2(16.0, 6.0))
	await process_frame
	_check(zone.contains_world_point(Vector3(0.0, 1.0, 7.0)), "Rotated includes long axis")
	_check(not zone.contains_world_point(Vector3(7.0, 1.0, 0.0)), "Rotated excludes short axis")

	# Empty-interior check: center stays < 0.02 when neighbors within 2m are below threshold.
	var wide := DENSE_FOG_SCENE.instantiate() as DenseFogZone
	wide.size = Vector2(20.0, 16.0)
	wide.reveal_radius_meters = 8.0
	wide.fog_clear_speed = 4.0
	wide.require_mist_vision = false
	wide.player = player
	root.add_child(wide)
	await process_frame
	wide.set_process(false)
	player.position = Vector3(0.0, 0.0, 0.0)
	_step_node(wide, 15)
	player.position = Vector3(0.0, 0.0, 28.0)
	_step_node(wide, 5)
	_check(
		wide.get_fog_density_at_world_point(Vector3(0.0, 1.0, 0.0)) < 0.02,
		"Empty cleared interior never thickens spontaneously without nearby fog"
	)
	wide.queue_free()

	adjacent.queue_free()
	zone.queue_free()
	player.queue_free()
	await process_frame


func _make_player_strike(player: Player) -> DamageContext:
	var strike := DamageContext.new()
	strike.source = player
	strike.source_team = CombatTeams.PLAYER
	strike.amount_hp = 1.0
	strike.base_amount_hp = 1.0
	return strike


func _test_swamp_flora_system() -> void:
	_check(
		(
			SILAS_CATALOG.validate().is_empty()
			and SILAS_CATALOG.get_offer(&"mist_vision_potion") == null
		),
		"Old Mist-Sight Elixir offer removed cleanly while Silas catalog stays valid"
	)

	var player := _create_test_player()
	var player_data := PlayerData.new()
	player_data.move_speed = 6.0
	player.data = player_data
	var health := HealthComponent.new()
	health.name = "HealthComponent"
	health.init(8.0)
	player.hp = health
	player.add_child(health)
	player.position = Vector3(0.0, 0.0, 2.0)
	root.add_child(player)

	var fog_zone := DENSE_FOG_SCENE.instantiate() as DenseFogZone
	fog_zone.size = Vector2(12.0, 12.0)
	fog_zone.player = player
	root.add_child(fog_zone)

	var bloom := LUMINOUS_BLOOM_SCENE.instantiate() as LuminousBloom
	bloom.position = Vector3(0.0, 0.0, 0.0)
	root.add_child(bloom)
	await process_frame

	_check(not bloom.is_dormant() and bloom.hits_required == 3, "LuminousBloom needs 3 hits")
	var visual_y := bloom.visual_root.position.y if bloom.visual_root else 0.0
	bloom._process(0.25)
	_check(
		bloom.visual_root != null and is_equal_approx(bloom.visual_root.position.y, visual_y),
		"Swamp flora sways horizontally without vertical Y bobbing"
	)
	var bloom_block := bloom.get_node_or_null("MovementBody/CollisionShape3D") as CollisionShape3D
	_check(
		bloom_block != null and not bloom_block.disabled,
		"Living swamp flora enables solid MovementBody blocker collider"
	)
	bloom.receive_damage(_make_player_strike(player))
	bloom.receive_damage(_make_player_strike(player))
	_check(
		not bloom.is_dormant() and not player.has_mist_vision(),
		"LuminousBloom endures first two strikes before felling on hit 3"
	)
	var bloom_dmg := bloom.receive_damage(_make_player_strike(player))
	_check(bloom_dmg > 0.0 and bloom.is_dormant(), "LuminousBloom falls on hit 3")
	await process_frame
	_check(bloom_block.disabled, "Broken LuminousBloom disables solid MovementBody blocker")
	var bloom_fx_ok := (
		player.has_mist_vision()
		and is_equal_approx(player.mist_vision_remaining, bloom.vision_duration_seconds)
	)
	_check(bloom_fx_ok, "Hitting LuminousBloom grants direct Mist-Sight buff without item")
	_check(
		fog_zone.get_fog_density_at_world_point(bloom.global_position) > 0.85,
		"LuminousBloom fades nearby dense fog smoothly instead of frame-0 snap"
	)
	_step_node(fog_zone, 18)
	_check(
		fog_zone.get_fog_density_at_world_point(bloom.global_position) < 0.45,
		"LuminousBloom burst clears nearby dense fog over ~1.8 s"
	)
	_check(
		is_zero_approx(bloom.receive_damage(_make_player_strike(player))),
		"Dormant LuminousBloom ignores hits until regrown"
	)
	bloom._process(bloom.respawn_seconds + 0.25)
	await process_frame
	_check(
		not bloom.is_dormant() and not bloom_block.disabled,
		"LuminousBloom regrows after respawn cooldown and restores solid blocker"
	)

	var base_speed := player._get_move_speed()
	var bulb := GALE_BULB_SCENE.instantiate() as GaleBulb
	bulb.position = Vector3(4.0, 0.0, 0.0)
	root.add_child(bulb)
	await process_frame
	var bulb_block := bulb.get_node_or_null("MovementBody/CollisionShape3D") as CollisionShape3D
	_check(bulb_block != null and not bulb_block.disabled, "GaleBulb blocks player until felled")
	player.global_position = Vector3(6.0, 0.0, 0.0)
	bulb.receive_damage(_make_player_strike(player))
	bulb.receive_damage(_make_player_strike(player))
	_check(not bulb.is_dormant() and not player.has_speed_boost(), "GaleBulb endures 2 strikes")
	bulb.receive_damage(_make_player_strike(player))
	_check(
		(
			bulb.is_dormant()
			and player.has_speed_boost()
			and player._get_move_speed() > base_speed * 1.35
		),
		"GaleBulb triggers Wind Surge on hit 3 and boosts move speed"
	)
	_check(
		is_zero_approx(player._environment_push_remaining),
		"Breaking GaleBulb grants buff without unexpectedly flinging Foxy away"
	)

	var pod := MIRE_SPORE_POD_SCENE.instantiate() as MireSporePod
	pod.position = Vector3(-4.0, 0.0, 0.0)
	root.add_child(pod)
	await process_frame
	var pod_block := pod.get_node_or_null("MovementBody/CollisionShape3D") as CollisionShape3D
	_check(pod_block != null and not pod_block.disabled, "MireSporePod blocks movement")
	player.speed_boost_remaining = 0.0
	player.global_position = Vector3(-2.5, 0.0, 0.0)
	var hp_before := health.get_current_hp()
	pod.receive_damage(_make_player_strike(player))
	pod.receive_damage(_make_player_strike(player))
	_check(not pod.is_dormant() and not player.is_dizzy(), "MireSporePod endures 2 strikes")
	pod.receive_damage(_make_player_strike(player))
	await process_frame
	await process_frame
	_check(pod.is_dormant(), "MireSporePod bursts and enters dormant cooldown on hit 3")
	var wave := player.get_node_or_null(String(Player.DIZZY_OVERLAY_NAME)) as DizzyWaveOverlay
	var pod_ok := player.is_dizzy() and player.is_snared() and player.is_poisoned()
	pod_ok = pod_ok and is_zero_approx(player._environment_push_remaining)
	pod_ok = pod_ok and wave != null and wave.is_active()
	_check(pod_ok, "MireSporePod triggers unified DizzyWaveOverlay without duplicate overlays")
	var hp_drop_ok := is_equal_approx(health.get_current_hp(), hp_before - pod.hazard_damage_hp)
	_check(hp_drop_ok, "MireSporePod deals configured non-lethal hazard HP damage")
	_check(player._get_move_speed() < base_speed * 0.6, "MireSporePod snare sharply slows")
	for src in [MushroomSporeCloud.new(), VenomAcidPool.new(), FireflyPollenField.new()]:
		wave.clear()
		player.poison_remaining = 0.0
		var tick := DamageContext.new()
		tick.source = src
		tick.source_team = CombatTeams.ENEMY
		tick.amount_hp = 0.5
		tick.tag = &"poison"
		player.receive_damage(tick)
		src.free()
	await process_frame
	await process_frame
	_check(wave.is_active(), "Mushroom, VenomVine, and Firefly poison reuse DizzyWaveOverlay")

	var step_pod := MIRE_SPORE_POD_SCENE.instantiate() as MireSporePod
	step_pod.touch_trigger_radius_meters = 1.2
	step_pod.position = Vector3(-8.0, 0.0, 0.0)
	root.add_child(step_pod)
	await process_frame
	player.global_position = Vector3(-7.2, 0.0, 0.0)
	step_pod._process(0.1)
	_check(step_pod.is_dormant(), "SwampFloraPlant supports optional touch trigger")

	step_pod.queue_free()
	pod.queue_free()
	bulb.queue_free()
	bloom.queue_free()
	fog_zone.queue_free()
	player.queue_free()
	await process_frame


func _test_mud_zone_system() -> void:
	var player := _create_test_player()
	var player_data := PlayerData.new()
	player_data.move_speed = 6.0
	player.data = player_data
	player.position = Vector3(12.0, 0.0, 0.0)
	root.add_child(player)
	var base_speed: float = player._get_move_speed()
	_check(is_equal_approx(base_speed, 6.0), "Test player starts with positive base move speed")

	var dash_rejections := [0]
	player.action_rejected.connect(
		func(action_name: StringName) -> void:
			if action_name == &"dash":
				dash_rejections[0] += 1
	)

	var mud_a := MUD_ZONE_SCENE.instantiate() as MudZone
	_check(mud_a != null, "MudZone scene instantiates cleanly")
	mud_a.name = "MudUnitA"
	mud_a.terrain_style = MudZone.TerrainStyle.BOG_PEAT
	mud_a.size = Vector2(5.0, 4.0)
	mud_a.player = player
	root.add_child(mud_a)
	await process_frame
	mud_a.set_process(false)

	var decal := mud_a.get_node_or_null("MudDecal") as MeshInstance3D
	var decal_plane := decal.mesh as PlaneMesh if decal != null else null
	var decal_mat := decal_plane.material as ShaderMaterial if decal_plane != null else null
	var anim_pool := mud_a.get_node_or_null("MudAnimPool") as MudAnimPool
	var decal_ok := (
		decal != null
		and decal_mat != null
		and anim_pool != null
		and decal_mat.get_shader_parameter("trail_map") is Texture2D
	)
	_check(decal_ok, "MudZone builds terrain ShaderMaterial with trail_map and MudAnimPool")

	var seen_textures := {}
	for v_idx in range(2):
		mud_a.terrain_style = v_idx as MudZone.TerrainStyle
		_check(mud_a.get_resolved_style_index() == v_idx, "Explicit style resolves index")
		var tex := decal_mat.get_shader_parameter("mud_texture") as Texture2D if decal_mat else null
		if tex != null:
			seen_textures[tex.resource_path] = true
	_check(seen_textures.size() == 2, "MudZone uses 2 seamless bubble-free terrain textures")
	mud_a.terrain_style = MudZone.TerrainStyle.RANDOM
	var random_indices := {}
	for sample_i in range(6):
		mud_a.position = Vector3(float(sample_i) * 3.7, 0.0, float(sample_i) * -2.3)
		var resolved := mud_a.get_resolved_style_index()
		_check(resolved >= 0 and resolved < 2, "RANDOM style resolves 0..1")
		random_indices[resolved] = true
	_check(random_indices.size() == 2, "RANDOM mixes peat and silt")
	mud_a.position = Vector3.ZERO
	mud_a.terrain_style = MudZone.TerrainStyle.BOG_PEAT
	_check(not mud_a.contains_world_point(Vector3(2.35, 0.0, 1.85)), "Ignores corners")
	mud_a.terrain_shape = MudZone.TerrainShape.BROAD_MARSH
	mud_a._rebuild_local_circles()
	mud_a._update_world_circles()
	_check(not mud_a.contains_world_point(Vector3(2.35, 0.0, 1.85)), "Drops square corners")
	mud_a.terrain_shape = MudZone.TerrainShape.ORGANIC_BOG
	mud_a._rebuild()
	mud_a._refresh_all_mud_clusters()
	var clean_ok := (
		not mud_a.is_player_inside()
		and not player.is_in_mud()
		and not player.is_dash_blocked()
		and is_equal_approx(player._get_move_speed(), base_speed)
	)
	_check(clean_ok, "Outside MudZone keeps clean feet, base speed, and unlocked Dash")
	var signal_counts := {"entered": 0, "exited": 0}
	mud_a.player_entered.connect(func(_p: Node3D) -> void: signal_counts["entered"] += 1)
	mud_a.player_exited.connect(func(_p: Node3D) -> void: signal_counts["exited"] += 1)
	player.position = Vector3(0.0, 0.0, 0.0)
	mud_a._process(0.1)
	var enter_ok: bool = (
		mud_a.is_player_inside()
		and player.is_in_mud()
		and signal_counts["entered"] == 1
		and is_equal_approx(player._get_move_speed(), base_speed * 0.3)
		and player.is_dash_blocked()
	)
	_check(enter_ok, "Entering MudZone marks is_in_mud(), slows to 30%, and blocks Dash")
	var stamp_ok := (
		mud_a.get_trail_stamp_count() >= 1
		and mud_a.get_trail_intensity_at_world_point(player.position) > 0.3
	)
	_check(stamp_ok, "Entering MudZone carves footprint depression into trail_map")
	player.position = Vector3(0.75, 0.0, 0.0)
	mud_a._process(0.1)
	var walk_ok := (
		mud_a.get_trail_stamp_count() >= 2
		and anim_pool.get_active_splash_count() >= 1
		and anim_pool.get_active_spread_count() >= 1
	)
	_check(walk_ok, "Walking carves successive footprints and plays splash/spread")
	_step_node(mud_a, 14, 0.16)
	var fade_ok := (
		mud_a.trail_lifetime_seconds <= 2.2
		and mud_a.get_trail_intensity_at_world_point(Vector3.ZERO) < 0.08
	)
	_check(fade_ok, "Circular mud footprints dissolve quickly (~1.8 s)")
	_check(anim_pool.get_active_bubble_count() >= 1, "Animated mud bubbles emerge dynamically")
	player.request_dash()
	_check(
		player.dash_buffer_remaining <= 0.0 and dash_rejections[0] == 1,
		"request_dash() rejects buffered dash and emits dash rejection while mired"
	)

	# Overlapping mud terrain: leaving mud_a while still inside mud_b preserves mud state & slow.
	var mud_b := MUD_ZONE_SCENE.instantiate() as MudZone
	mud_b.name = "MudUnitB"
	mud_b.terrain_style = MudZone.TerrainStyle.WET_SILT
	mud_b.size = Vector2(5.0, 4.0)
	mud_b.position = Vector3(2.0, 0.0, 0.0)
	mud_b.player = player
	root.add_child(mud_b)
	await process_frame
	mud_b.set_process(false)

	player.position = Vector3(1.0, 0.0, 0.0)
	mud_a._process(0.1)
	mud_b._process(0.1)
	var b_decal := mud_b.get_node_or_null("MudDecal") as MeshInstance3D
	_check(
		(
			mud_a.is_cluster_leader()
			and not mud_b.is_cluster_leader()
			and b_decal != null
			and not b_decal.visible
			and mud_a.get_cluster_circle_count() >= 10
			and mud_a.is_player_inside()
			and mud_b.is_player_inside()
			and player.is_in_mud()
		),
		"Overlapping MudZones merge onto one seamless borderless cluster mesh"
	)

	player.position = Vector3(3.4, 0.0, 0.0)
	mud_a._process(0.1)
	mud_b._process(0.1)
	_check(
		(
			not mud_a.is_player_inside()
			and mud_b.is_player_inside()
			and player.is_in_mud()
			and signal_counts["exited"] == 1
			and player.is_dash_blocked()
			and is_equal_approx(player._get_move_speed(), base_speed * 0.3)
		),
		"Exiting one MudZone keeps 30% mud speed and dash lock while in mud_b"
	)

	# GaleBulb Wind Surge unlocks full normal speed (with boost) and normal Dash inside mud.
	var bulb := GALE_BULB_SCENE.instantiate() as GaleBulb
	bulb.position = Vector3(3.0, 0.0, 0.0)
	bulb.player = player
	root.add_child(bulb)
	await process_frame
	var triggered := bulb.trigger_on_player(player)
	_check(triggered and player.has_speed_boost(), "GaleBulb grants Wind Surge in mud")
	_check(
		(
			not player.is_dash_blocked()
			and player._get_move_speed() >= base_speed * bulb.speed_boost_multiplier - 0.05
		),
		"GaleBulb buff ignores mud slowdown and unlocks Shift Dash inside mud"
	)
	player.request_dash()
	_check(player.dash_buffer_remaining > 0.0, "request_dash() succeeds in mud while buffed")
	player.speed_boost_remaining = 0.0
	_check(
		player.is_dash_blocked() and is_equal_approx(player._get_move_speed(), base_speed * 0.3),
		"Expired GaleBulb buff restores mud 30% slow and Dash lock while inside mud"
	)

	mud_b.enabled = false
	_check(
		not player.is_dash_blocked() and not mud_b.is_player_inside(),
		"Disabling MudZone immediately restores dash and clears mud penalty"
	)
	mud_b.enabled = true
	mud_b._process(0.1)
	_check(player.is_dash_blocked(), "Re-enabling MudZone restores dash lock while inside")

	mud_b.queue_free()
	await process_frame
	_check(not player.is_dash_blocked(), "Freeing MudZone clears slow and dash lock cleanly")

	bulb.queue_free()
	mud_a.queue_free()
	player.queue_free()
	await process_frame


func _test_fog_test_room_scene() -> void:
	var room := FOG_TEST_SCENE.instantiate()
	_check(room != null, "fog_test.tscn instantiates cleanly")
	root.add_child(room)
	await process_frame
	var room_cloud := room.get_node_or_null("AmbientFogCloud") as AmbientFogCloud
	var room_zone := room.get_node_or_null("DenseFogZone_West") as DenseFogZone
	var sync_ok := room_cloud != null and room_zone != null
	if sync_ok:
		sync_ok = is_equal_approx(room_cloud.fog_density, 1.0)
		sync_ok = sync_ok and is_equal_approx(room_cloud.blind_clear_out_speed, 0.56)
		sync_ok = sync_ok and is_equal_approx(room_cloud.screen_center_window_radius, 0.11)
		sync_ok = sync_ok and is_equal_approx(room_cloud.mist_vision_transition_speed, 0.62)
		sync_ok = sync_ok and is_equal_approx(room_zone.fog_clear_speed, 0.85)
	_check(sync_ok, "fog_test.tscn matches base AmbientFogCloud and DenseFogZone tuning")
	var bloom := room.get_node_or_null("LuminousBloom_Entry") as LuminousBloom
	var bulb := room.get_node_or_null("GaleBulb_South") as GaleBulb
	var pod := room.get_node_or_null("MireSporePod_West") as MireSporePod
	_check(bloom != null and bulb != null and pod != null, "Room places all 3 flora plants")
	var mud_sw := room.get_node_or_null("MudZone_SouthWest") as MudZone
	var mud_east := room.get_node_or_null("MudZone_EastChannel") as MudZone
	var mud_center := room.get_node_or_null("MudZone_CenterSwamp") as MudZone
	var mud_deep := room.get_node_or_null("MudZone_DeepFog") as MudZone
	var has_muds := mud_sw != null and mud_east != null and mud_center != null and mud_deep != null
	_check(has_muds, "fog_test room places swamp mud terrain zones")
	if has_muds:
		var terrain_ok := mud_center.get_resolved_style_index() == 0
		terrain_ok = terrain_ok and mud_east.get_resolved_style_index() == 1
		terrain_ok = terrain_ok and mud_center.size.x >= 10.0
		_check(terrain_ok, "fog_test room uses large bog peat and wet silt terrain regions")
	var foxy := room.get_node_or_null("Foxy") as Player
	var hud := room.get_node_or_null("Foxy/PlayerHUD")
	var flora_fx := foxy.get_node_or_null("Effects/SwampFloraFeedback") as Node3D if foxy else null
	var fx_clean := hud != null and hud.get_node_or_null("StatusBadges") == null
	if fx_clean and flora_fx != null:
		fx_clean = flora_fx.get_node_or_null("FloraCalloutLayer") == null
		fx_clean = fx_clean and flora_fx.get_node_or_null("MistSightRing") == null
		fx_clean = fx_clean and flora_fx.get_node_or_null("WindSurgeRing") == null
		fx_clean = fx_clean and flora_fx.get_node_or_null("MireAnchorRing") == null
	else:
		fx_clean = false
	_check(fx_clean, "No status text badges, callouts, or ground halo rings on HUD/player")
	if foxy != null and bloom != null and bulb != null:
		bloom.trigger_on_player(foxy)
		bulb.trigger_on_player(foxy)
		await process_frame
		var firefly := flora_fx.get_node_or_null("MistFirefly0") as Sprite3D if flora_fx else null
		var wind_wisp := flora_fx.get_node_or_null("WindWisp0") as Sprite3D if flora_fx else null
		_check(
			foxy.has_mist_vision() and firefly != null and firefly.visible,
			"LuminousBloom activates MistFirefly orbs directly on player"
		)
		_check(
			foxy.has_speed_boost() and wind_wisp != null and wind_wisp.visible,
			"GaleBulb activates WindWisp orbs directly on player"
		)
	if foxy != null and mud_center != null:
		foxy.mist_vision_remaining = 0.0
		foxy.speed_boost_remaining = 0.0
		await process_frame
		var normal_speed := foxy._get_move_speed()
		var fsm := foxy.get_node_or_null("FSM") as Fsm
		var idle_state := foxy.get_node_or_null("States/Idle") as PlayerState
		var run_state := foxy.get_node_or_null("States/Run") as PlayerState
		var dash_state := foxy.get_node_or_null("States/Dash") as PlayerState
		var run_dust := foxy.get_node_or_null("Effects/RunDustEffect") as Node3D
		var dust_particle := (
			run_dust.get_node_or_null("Particle") as GPUParticles3D if run_dust else null
		)
		foxy._environment_push_remaining = 0.0
		foxy.velocity = Vector3(0.0, -2.0, 0.0)
		foxy.global_position = Vector3(
			mud_center.global_position.x, 0.14, mud_center.global_position.z
		)
		await physics_frame
		await physics_frame
		mud_center._process(0.1)
		await process_frame
		await process_frame
		var no_mud_particles := (
			flora_fx != null
			and flora_fx.get_node_or_null("MireBootOrb0") == null
			and flora_fx.get_node_or_null("MireDroplets") == null
		)
		var mire_ok := (
			foxy.is_in_mud()
			and foxy.is_dash_blocked()
			and is_equal_approx(foxy._get_move_speed(), normal_speed * 0.3)
			and no_mud_particles
		)
		_check(mire_ok, "Stepping into MudZone slows speed to 30% without particles around Foxy")
		if fsm != null and run_state != null and run_dust != null and dust_particle != null:
			fsm.change_state(run_state)
			fsm._update(0.016)
			foxy.velocity = Vector3(3.0, 0.0, 0.0)
			run_dust._process(0.1)
			_check(not dust_particle.emitting, "RunDustEffect suppresses dry dirt dust inside mud")
			fsm.change_state(idle_state)
			fsm._update(0.016)
		if fsm != null and idle_state != null and dash_state != null:
			var started_dash := [false]
			foxy.dash_started.connect(func() -> void: started_dash[0] = true)
			foxy.request_dash()
			_check(not idle_state.try_action_transition(), "try_action_transition blocks in mud")
			fsm.change_state(dash_state)
			fsm._update(0.016)
			fsm._update(0.016)
			var blocked_ok: bool = (
				not bool(dash_state.get("active"))
				and not started_dash[0]
				and fsm.current_state != dash_state
			)
			_check(blocked_ok, "PlayerDash rejects transition while mired in swamp mud")
		foxy.apply_speed_boost(3.0, 1.5)
		await process_frame
		var boost_ok := not foxy.is_dash_blocked() and foxy._get_move_speed() > normal_speed
		_check(boost_ok, "Wind buff inside mud unlocks Shift dash and speed")
		foxy.speed_boost_remaining = 0.0
		await process_frame
		foxy.velocity = Vector3.ZERO
		foxy.global_position = Vector3(0.0, 0.14, 8.5)
		mud_center._process(0.1)
		await process_frame
		await process_frame
		_check(not foxy.is_dash_blocked(), "Leaving mud puddle unlocks Shift dash cleanly")
	if foxy != null and pod != null:
		pod.trigger_on_player(foxy)
		await process_frame
		await process_frame
		var spore_motes := (
			flora_fx.get_node_or_null("SporeDebuffMotes") as GPUParticles3D if flora_fx else null
		)
		var w := foxy.get_node_or_null(String(Player.DIZZY_OVERLAY_NAME)) as DizzyWaveOverlay
		var spore_ok := (foxy.is_dizzy() or foxy.is_poisoned()) and spore_motes != null
		spore_ok = spore_ok and spore_motes.emitting and w != null and w.is_active()
		_check(spore_ok, "MireSporePod triggers unified dizzy wave distortion and SporeDebuffMotes")
	if foxy != null and is_instance_valid(foxy.camera):
		var cam := foxy.camera as BoundedFollowCamera3D
		foxy.global_position = Vector3(-5.0, 1.5, -4.0)
		await physics_frame
		await process_frame
		cam._process(0.1)
		var cam_ok := foxy.scale.is_equal_approx(Vector3.ONE)
		cam_ok = cam_ok and absf(cam.global_position.x - foxy.global_position.x) < 1.0
		cam_ok = cam_ok and cam.global_position.z < 28.0
		_check(cam_ok, "fog_test camera follows Foxy freely along X and Z")
	room.queue_free()
	await process_frame
