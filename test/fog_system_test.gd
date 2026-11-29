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
			cloud.screen_base_opacity >= 0.5
			and cloud.screen_edge_opacity >= 0.85
			and cloud.screen_center_clarity <= 0.30
			and cloud.base_cloud_opacity >= 0.65
		),
		"Type 1 uses strong blinding haze and dense overhead cloud defaults"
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

	var vision_player := _create_test_player()
	vision_player.position = Vector3(0.0, 0.0, 20.0)
	root.add_child(vision_player)
	cloud.set_player(vision_player)

	var gate_zone := DENSE_FOG_SCENE.instantiate() as DenseFogZone
	gate_zone.size = Vector2(8.0, 8.0)
	root.add_child(gate_zone)
	await process_frame

	cloud._process(0.5)
	cloud._process(0.5)
	_check(
		(
			cloud.blind_only_inside_fog_zone
			and is_equal_approx(cloud.get_veil_vision_multiplier(), cloud.outside_screen_veil_scale)
		),
		"Type 1 stays subtle outside fog zones instead of blinding the whole screen everywhere"
	)

	vision_player.position = Vector3(0.0, 0.0, 0.0)
	cloud._process(0.5)
	cloud._process(0.5)
	_check(
		(
			is_equal_approx(cloud.get_veil_vision_multiplier(), 1.0)
			and haze_mat != null
			and is_equal_approx(float(haze_mat.get_shader_parameter("veil_vision_scale")), 1.0)
		),
		"Entering fog zone without Mist-Sight Elixir activates full Type 1 blinding"
	)
	vision_player.apply_mist_vision(5.0)
	cloud._process(0.5)
	cloud._process(0.5)
	_check(
		(
			cloud.get_veil_vision_multiplier() <= cloud.mist_vision_veil_scale + 0.02
			and cloud_mat != null
			and is_equal_approx(float(cloud_mat.get_shader_parameter("fog_density")), 1.55)
		),
		"Mist-Sight dims blinding screen veil inside fog while leaving high clouds intact"
	)
	vision_player.mist_vision_remaining = 0.0
	cloud._process(0.5)
	cloud._process(0.5)
	_check(
		is_equal_approx(cloud.get_veil_vision_multiplier(), 1.0),
		"Expired Mist-Sight restores Type 1 blinding veil while still inside fog zone"
	)
	vision_player.position = Vector3(0.0, 0.0, 20.0)
	cloud._process(0.5)
	cloud._process(0.5)
	_check(
		is_equal_approx(cloud.get_veil_vision_multiplier(), cloud.outside_screen_veil_scale),
		"Walking back outside fog zone removes screen blinding automatically"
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
	_check(zone.require_mist_vision, "DenseFogZone gates path clearing behind Mist-Sight")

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

	# Entering or approaching without Mist-Sight Elixir keeps fog completely sealed.
	player.position = Vector3(0.0, 0.0, 9.2)
	for _i in range(15):
		zone._process(0.1)
	_check(not zone.is_player_clearing(), "Approaching without Mist-Sight does not clear edge fog")
	_check(
		zone.get_fog_density_at_world_point(Vector3(0.0, 1.0, 7.8)) > 0.95,
		"Edge fog stays dense without Mist-Sight Elixir"
	)

	player.position = Vector3(-4.0, 0.0, -2.0)
	for _i in range(15):
		zone._process(0.1)
	_check(zone.is_player_inside(), "Player inside without item still updates inside state")
	_check(signal_counts["entered"] == 1, "player_entered still fires without Mist-Sight Elixir")
	_check(not zone.is_player_clearing(), "Walking into fog without item does not clear path")
	_check(is_zero_approx(zone.get_reveal_amount()), "Reveal meter stays 0 without Mist-Sight")
	_check(
		not zone.is_point_revealed(Vector3(-4.0, 1.0, -2.0)),
		"Player remains hidden in dense fog when entering without Mist-Sight item"
	)

	player.position = Vector3(0.0, 0.0, 16.0)
	for _i in range(2):
		zone._process(0.1)
	_check(signal_counts["exited"] == 1, "player_exited fires cleanly when leaving sealed fog")
	signal_counts["entered"] = 0
	signal_counts["exited"] = 0

	# Using Mist-Sight Elixir opens close-range path clearing including outside approach.
	player.apply_mist_vision(20.0)
	player.position = Vector3(0.0, 0.0, 9.2)
	for _i in range(20):
		zone._process(0.1)
	_check(not zone.is_player_inside(), "Player outside border does not trigger inside signal")
	_check(zone.is_player_clearing(), "Approaching player clears fog once Mist-Sight is active")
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

	# Mist-Sight expiry while still inside fog seals the pocket back up smoothly.
	player.position = Vector3(0.0, 0.0, 0.0)
	player.apply_mist_vision(10.0)
	for _i in range(20):
		zone._process(0.1)
	_check(zone.is_point_revealed(Vector3(0.0, 1.0, 0.0)), "Mist-Sight opens interior pocket")
	player.mist_vision_remaining = 0.0
	for _i in range(42):
		zone._process(0.1)
	_check(not zone.is_player_clearing(), "Clearing stops once Mist-Sight Elixir expires")
	_check(
		zone.get_fog_density_at_world_point(Vector3(0.0, 1.0, 0.0)) > 0.85,
		"Expired Mist-Sight lets surrounding dense fog seal back around Foxy"
	)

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
	wide.require_mist_vision = false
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

	_check(not bloom.is_dormant(), "LuminousBloom starts active")
	_check(
		(
			bloom.get_node_or_null("GroundAuraRing") == null
			and bloom.get_node_or_null("ProximityHintLabel") == null
		),
		"Plants do not add ground aura circles or labels under props"
	)
	var bloom_dmg := bloom.receive_damage(_make_player_strike(player))
	_check(bloom_dmg > 0.0 and bloom.is_dormant(), "LuminousBloom activates immediately when hit")
	_check(
		(
			player.has_mist_vision()
			and is_equal_approx(player.mist_vision_remaining, bloom.vision_duration_seconds)
		),
		"Hitting LuminousBloom grants direct Mist-Sight buff without inventory item"
	)
	_check(
		fog_zone.get_fog_density_at_world_point(bloom.global_position) < 0.45,
		"Hitting LuminousBloom immediately clears local dense fog around bloom"
	)
	_check(
		is_zero_approx(bloom.receive_damage(_make_player_strike(player))),
		"Dormant LuminousBloom ignores hits until regrown"
	)
	bloom._process(bloom.respawn_seconds + 0.25)
	_check(not bloom.is_dormant(), "LuminousBloom regrows after respawn cooldown")

	var base_speed := player._get_move_speed()
	var bulb := GALE_BULB_SCENE.instantiate() as GaleBulb
	bulb.position = Vector3(4.0, 0.0, 0.0)
	root.add_child(bulb)
	await process_frame
	player.global_position = Vector3(6.0, 0.0, 0.0)
	bulb.receive_damage(_make_player_strike(player))
	_check(bulb.is_dormant(), "GaleBulb triggers and enters dormant regrowth")
	_check(player.has_speed_boost(), "Hitting GaleBulb applies Wind Surge speed boost")
	_check(
		player._get_move_speed() > base_speed * 1.35,
		"GaleBulb increases effective player movement speed"
	)
	_check(
		player._environment_push_remaining > 0.0 and player._environment_push_direction.x > 0.9,
		"GaleBulb launches player outward via Blast-Cone push (works without Dash)"
	)

	var pod := MIRE_SPORE_POD_SCENE.instantiate() as MireSporePod
	pod.position = Vector3(-4.0, 0.0, 0.0)
	root.add_child(pod)
	await process_frame
	player.speed_boost_remaining = 0.0
	player.global_position = Vector3(-2.5, 0.0, 0.0)
	var hp_before := health.get_current_hp()
	pod.receive_damage(_make_player_strike(player))
	_check(pod.is_dormant(), "MireSporePod bursts and enters dormant cooldown on hit")
	_check(
		player.is_dizzy() and player.is_snared() and player.is_poisoned(),
		"Hitting MireSporePod applies dizzy, snare, and poison debuffs directly"
	)
	_check(
		is_equal_approx(health.get_current_hp(), hp_before - pod.hazard_damage_hp),
		"MireSporePod deals configured non-lethal hazard HP damage"
	)
	_check(
		player._get_move_speed() < base_speed * 0.6,
		"MireSporePod snare sharply slows player movement"
	)

	var step_pod := MIRE_SPORE_POD_SCENE.instantiate() as MireSporePod
	step_pod.touch_trigger_radius_meters = 1.2
	step_pod.position = Vector3(-8.0, 0.0, 0.0)
	root.add_child(step_pod)
	await process_frame
	player.global_position = Vector3(-7.2, 0.0, 0.0)
	step_pod._process(0.1)
	_check(
		step_pod.is_dormant(),
		"SwampFloraPlant supports optional proximity step trigger when configured"
	)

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
	_check(
		(
			decal != null
			and decal_mat != null
			and decal_mat.get_shader_parameter("trail_map") is Texture2D
			and anim_pool != null
		),
		"MudZone builds terrain ShaderMaterial with snow-style trail_map and MudAnimPool"
	)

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
	for sample_i in range(8):
		mud_a.position = Vector3(float(sample_i) * 3.7, 0.0, float(sample_i) * -2.3)
		var resolved := mud_a.get_resolved_style_index()
		_check(resolved >= 0 and resolved < 2, "RANDOM style resolves within 0..1 range")
		random_indices[resolved] = true
	_check(random_indices.size() == 2, "RANDOM style mixes bog peat and wet silt textures")
	mud_a.position = Vector3.ZERO
	mud_a.terrain_style = MudZone.TerrainStyle.BOG_PEAT

	_check(not mud_a.contains_world_point(Vector3(2.35, 0.0, 1.85)), "Ignores rectangle corners")
	_check(
		not mud_a.is_player_inside() and not player.is_in_mud() and not player.is_dash_blocked(),
		"Outside MudZone keeps clean feet and unlocked Dash"
	)
	_check(is_equal_approx(player._get_move_speed(), base_speed), "Outside mud keeps base speed")

	var signal_counts := {"entered": 0, "exited": 0}
	mud_a.player_entered.connect(func(_p: Node3D) -> void: signal_counts["entered"] += 1)
	mud_a.player_exited.connect(func(_p: Node3D) -> void: signal_counts["exited"] += 1)

	player.position = Vector3(0.0, 0.0, 0.0)
	mud_a._process(0.1)
	_check(
		mud_a.is_player_inside() and player.is_in_mud() and signal_counts["entered"] == 1,
		"Entering MudZone marks is_in_mud() and emits player_entered"
	)
	_check(
		is_equal_approx(player._get_move_speed(), base_speed * 0.5) and player.is_dash_blocked(),
		"MudZone applies -50% movement speed and blocks Shift dash"
	)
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
	for _tick_i in range(14):
		mud_a._process(0.16)
	var faded_ok := (
		mud_a.trail_lifetime_seconds <= 2.2
		and mud_a.get_trail_intensity_at_world_point(Vector3.ZERO) < 0.08
	)
	_check(faded_ok, "Circular mud footprints dissolve quickly (~1.8 s)")
	_check(anim_pool.get_active_bubble_count() >= 1, "Animated mud bubbles emerge dynamically")
	player.request_dash()
	_check(
		player.dash_buffer_remaining <= 0.0 and dash_rejections[0] == 1,
		"request_dash() rejects buffered dash and emits &" + '"dash" rejection while mired'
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
	_check(
		mud_a.is_player_inside() and mud_b.is_player_inside() and player.is_in_mud(),
		"Player tracks inside state for both overlapping MudZones"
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
			and is_equal_approx(player._get_move_speed(), base_speed * 0.5)
		),
		"Exiting one overlapping MudZone preserves is_in_mud, slow, and dash lock until leaving all mud"
	)

	# GaleBulb Wind Surge & blast push still launch Foxy out of sticky mud.
	var bulb := GALE_BULB_SCENE.instantiate() as GaleBulb
	bulb.position = Vector3(3.0, 0.0, 0.0)
	bulb.player = player
	root.add_child(bulb)
	await process_frame
	var triggered := bulb.trigger_on_player(player)
	_check(triggered, "GaleBulb triggers cleanly while Foxy stands in mud")
	_check(player.has_speed_boost(), "GaleBulb grants Wind Surge while mired")
	_check(
		player._environment_push_remaining > 0.0 and player._environment_push_speed > 5.0,
		"GaleBulb applies Blast-Cone push velocity while mired"
	)
	_check(
		player._get_move_speed() > base_speed * 0.5,
		(
			"Wind Surge increases speed above pure mud slow (got %.3f vs base %.3f, boost %.2f)"
			% [player._get_move_speed(), base_speed, player._speed_boost_multiplier]
		)
	)

	mud_b.enabled = false
	_check(
		not player.is_dash_blocked() and not mud_b.is_player_inside(),
		"Disabling an active MudZone immediately restores dash and clears mud penalty"
	)
	mud_b.enabled = true
	mud_b._process(0.1)
	_check(player.is_dash_blocked(), "Re-enabling MudZone restores dash lock while inside")

	mud_b.queue_free()
	await process_frame
	_check(
		not player.is_dash_blocked(),
		"Freeing MudZone clears surface slow and dash lock cleanly in _exit_tree"
	)

	bulb.queue_free()
	mud_a.queue_free()
	player.queue_free()
	await process_frame


func _test_fog_test_room_scene() -> void:
	var room := FOG_TEST_SCENE.instantiate()
	_check(room != null, "fog_test.tscn instantiates cleanly")
	root.add_child(room)
	await process_frame
	_check(room.get_node_or_null("AmbientFogCloud") is AmbientFogCloud, "Room owns Type 1 fog")
	_check(room.get_node_or_null("DenseFogZone_West") is DenseFogZone, "Room owns West Type 2 fog")
	var bloom := room.get_node_or_null("LuminousBloom_Entry") as LuminousBloom
	var bulb := room.get_node_or_null("GaleBulb_South") as GaleBulb
	var pod := room.get_node_or_null("MireSporePod_West") as MireSporePod
	_check(
		bloom != null and bulb != null and pod != null,
		"fog_test room places all three swamp flora plant types"
	)
	var mud_sw := room.get_node_or_null("MudZone_SouthWest") as MudZone
	var mud_east := room.get_node_or_null("MudZone_EastChannel") as MudZone
	var mud_center := room.get_node_or_null("MudZone_CenterSwamp") as MudZone
	var mud_deep := room.get_node_or_null("MudZone_DeepFog") as MudZone
	_check(
		mud_sw != null and mud_east != null and mud_center != null and mud_deep != null,
		"fog_test room places swamp mud terrain zones"
	)
	if mud_sw != null and mud_east != null and mud_center != null and mud_deep != null:
		_check(
			(
				mud_center.get_resolved_style_index() == 0
				and mud_east.get_resolved_style_index() == 1
				and mud_center.size.x >= 10.0
			),
			"fog_test room uses large bog peat and wet silt terrain regions"
		)
	var foxy := room.get_node_or_null("Foxy") as Player
	var hud := room.get_node_or_null("Foxy/PlayerHUD")
	var mist_badge := (
		hud.get_node_or_null("StatusBadges/MistVisionBadge") as Control if hud != null else null
	)
	var boost_badge := (
		hud.get_node_or_null("StatusBadges/SpeedBoostBadge") as Control if hud != null else null
	)
	var spore_badge := (
		hud.get_node_or_null("StatusBadges/SporeDebuffBadge") as Control if hud != null else null
	)
	var mire_badge := (
		hud.get_node_or_null("StatusBadges/MireBadge") as Control if hud != null else null
	)
	var flora_fx := foxy.get_node_or_null("Effects/SwampFloraFeedback") as Node3D if foxy else null
	var callout_layer := (
		flora_fx.get_node_or_null("FloraCalloutLayer") as CanvasLayer if flora_fx else null
	)
	var init_ok := (
		mist_badge != null
		and not mist_badge.visible
		and boost_badge != null
		and not boost_badge.visible
		and spore_badge != null
		and not spore_badge.visible
		and mire_badge != null
		and not mire_badge.visible
		and flora_fx != null
		and callout_layer != null
		and callout_layer.layer >= 2
	)
	_check(init_ok, "Swamp badges stay hidden initially and FloraCalloutLayer sits above fog")
	if foxy != null and bloom != null and bulb != null:
		bloom.trigger_on_player(foxy)
		bulb.trigger_on_player(foxy)
		await process_frame
		var mist_ring := flora_fx.get_node_or_null("MistSightRing") as Node3D if flora_fx else null
		var wind_ring := flora_fx.get_node_or_null("WindSurgeRing") as Node3D if flora_fx else null
		var firefly := flora_fx.get_node_or_null("MistFirefly0") as Sprite3D if flora_fx else null
		var wind_wisp := flora_fx.get_node_or_null("WindWisp0") as Sprite3D if flora_fx else null
		_check(
			foxy.has_mist_vision() and mist_badge.visible and mist_ring.visible and firefly.visible,
			"LuminousBloom activates MistSightBadge, ring, and MistFirefly orbs"
		)
		_check(
			(
				foxy.has_speed_boost()
				and boost_badge.visible
				and wind_ring.visible
				and wind_wisp.visible
			),
			"GaleBulb activates SpeedBoostBadge, ring, and WindWisp orbs"
		)
	if foxy != null and mud_center != null:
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
		var mire_ok := (
			foxy.is_in_mud()
			and foxy.is_dash_blocked()
			and mire_badge != null
			and mire_badge.visible
		)
		_check(mire_ok, "Stepping into MudZone activates mud state, dash block, and MireBadge")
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
			_check(
				not idle_state.try_action_transition(), "try_action_transition blocks dash in mud"
			)
			fsm.change_state(dash_state)
			fsm._update(0.016)
			fsm._update(0.016)
			var dash_blocked: bool = (
				not bool(dash_state.get("active"))
				and not started_dash[0]
				and fsm.current_state != dash_state
			)
			_check(dash_blocked, "PlayerDash rejects transition while mired in swamp mud")
		foxy.velocity = Vector3.ZERO
		foxy.global_position = Vector3(0.0, 0.14, 8.5)
		mud_center._process(0.1)
		await process_frame
		await process_frame
		_check(
			not foxy.is_dash_blocked() and mire_badge != null and not mire_badge.visible,
			"Leaving mud puddle hides MireBadge and unlocks Shift dash"
		)
	if foxy != null and pod != null:
		pod.trigger_on_player(foxy)
		await process_frame
		_check(
			(foxy.is_dizzy() or foxy.is_poisoned()) and spore_badge != null and spore_badge.visible,
			"Triggering MireSporePod activates SporeDebuffBadge on PlayerHUD"
		)
	room.queue_free()
	await process_frame
