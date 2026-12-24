extends RefCounted
## Draws Foxy's dormant particles, the effects of a room's enemies and the break effects of its
## destructible props once, behind the loading screen, so their shaders are compiled before a
## fight. WebGL otherwise freezes for seconds
## when such an effect first shows.
##
## Only presentation nodes are drawn: effect scripts are removed before anything enters the
## room, so nothing deals damage, plays sound or shakes the screen. Loaded at runtime by
## GameManager, because the effect classes name its autoload.

enum Effect {
	CRAB_SLAM,
	BARREL_INK,
	VENOM_SHOT,
	MUSHROOM_SPORES,
	MUSHROOM_CLOUD,
	PLAYER,
	DESTRUCTIBLES,
	PLAYER_WEAPONS,
	RAID_BURST,
	FLAT_TIDE,
	ELITE_FEEDBACK,
	SCENERY,
	WEAPON_LIGHT,
	CHARMS,
	CORAL_SKELETON,
	ELITE_CRAB,
	STORM_STRIKE,
	ROOM_SOURCES,
	ENEMY_SPINES,
	FIREFLY_BLAST,
}

## Effects of the scenes an enemy scene leads to are found by walking, so a scene listed here
## names its own effects and those of the scenes it is built from.
const ENEMY_EFFECTS: Dictionary[String, Array] = {
	"res://gameplay/enemies/crab/crab.tscn": [Effect.CRAB_SLAM],
	"res://gameplay/enemies/crab/elite_crab.tscn": [Effect.CRAB_SLAM, Effect.ELITE_CRAB],
	"res://gameplay/enemies/coral_skeleton/coral_skeleton.tscn": [Effect.CORAL_SKELETON],
	"res://gameplay/enemies/coral_skeleton/elite_coral_skeleton.tscn": [Effect.CORAL_SKELETON],
	"res://gameplay/enemies/barrel/barrel.tscn": [Effect.BARREL_INK],
	"res://gameplay/enemies/barrel/volatile_barrel.tscn": [Effect.BARREL_INK, Effect.STORM_STRIKE],
	"res://assets/spine/enemies/Enemy_Barrel/elite_barrel.tscn": [Effect.BARREL_INK],
	"res://gameplay/enemies/hermit_crab/stormshell_hermit.tscn": [Effect.STORM_STRIKE],
	"res://gameplay/enemies/hermit_crab/giant_stormshell.tscn": [Effect.STORM_STRIKE],
	"res://gameplay/enemies/venom_vine/venom_vine.tscn": [Effect.VENOM_SHOT],
	"res://gameplay/enemies/venom_vine/elite_venom_vine.tscn": [Effect.VENOM_SHOT],
	"res://gameplay/enemies/mushroom/mushroom.tscn": [Effect.MUSHROOM_CLOUD],
	"res://gameplay/enemies/mushroom/elite_mushroom.tscn":
	[Effect.MUSHROOM_SPORES, Effect.MUSHROOM_CLOUD],
	"res://gameplay/enemies/firefly/firefly.tscn": [Effect.FIREFLY_BLAST],
	"res://world/gimmick/raid/ground_burst_effect.tscn": [Effect.RAID_BURST],
	"res://world/gimmick/flat_tide/flat_tide_spawn_effect.tscn": [Effect.FLAT_TIDE],
}
## Elites also carry EliteFeedback, whose particles are built by script.
const ELITE_SCENES: PackedStringArray = [
	"res://gameplay/enemies/crab/elite_crab.tscn",
	"res://gameplay/enemies/hermit_crab/elite_hermit_crab.tscn",
	"res://assets/spine/enemies/Enemy_Barrel/elite_barrel.tscn",
	"res://gameplay/enemies/coral_skeleton/elite_coral_skeleton.tscn",
	"res://gameplay/enemies/mushroom/elite_mushroom.tscn",
]
const EFFECT_SCENES: Dictionary[Effect, Array] = {
	Effect.CRAB_SLAM: ["res://gameplay/enemies/crab/crab_slam_impact.tscn"],
	Effect.DESTRUCTIBLES: ["res://world/objects/destructible_smoke.tscn"],
	Effect.PLAYER_WEAPONS:
	[
		"res://gameplay/weapons/bow_hit_particles.tscn",
		"res://gameplay/weapons/bow_wall_hit_particles.tscn",
		"res://gameplay/weapons/bow_impact_vfx.tscn",
		"res://gameplay/weapons/harpoon_thrust_vfx.tscn",
		"res://gameplay/weapons/stormstring_burst.tscn",
		"res://gameplay/weapons/stormstring_flight_particles.tscn",
		"res://assets/vfx/aim_telegraph/Aim_Telegraph.tscn",
	],
	Effect.CORAL_SKELETON:
	[
		"res://gameplay/enemies/coral_skeleton/coral_skeleton_bullet.tscn",
		"res://gameplay/enemies/coral_skeleton/coral_skeleton_vfx.tscn",
	],
	Effect.RAID_BURST: ["res://world/gimmick/raid/ground_burst_effect.tscn"],
	Effect.FLAT_TIDE: ["res://world/gimmick/flat_tide/flat_tide_spawn_effect.tscn"],
	Effect.BARREL_INK:
	[
		"res://gameplay/enemies/barrel/barrel_muzzle_ink.tscn",
		"res://gameplay/enemies/barrel/barrel_bullet_impact.tscn",
		"res://gameplay/enemies/barrel/barrel_bullet.tscn",
	],
}
const CHARM_EFFECT_WARMUP = preload("res://gameplay/charms/charm_effect_warmup.gd")
## Every look but the sea geyser shares one ring and one bolt shader, so one strike covers them.
const LIGHTNING_PROFILE: StormStrikeProfile = preload(
	"res://world/gimmick/storm/profiles/storm_lightning.tres"
)
const BROOD_MARKER_METERS := 1.0
const WARMUP_DUST_COUNT := 4
const POPUP_CONFIG: DamagePopupConfig = preload("res://gameplay/combat/damage_popup_config.tres")
const DAGGER_FLASH_SHADER: Shader = preload("res://gameplay/weapons/dagger_hit_flash.gdshader")
const DAGGER_IMPACT_VFX: Script = preload("res://gameplay/weapons/dagger_impact_vfx.gd")
const POINT_PREVIEW_SHADER: Shader = preload("res://gameplay/weapons/point_attack_preview.gdshader")
## Ribbons whose meshes are built by script: the trails behind thrown daggers, arrows, pellets,
## charm shots and coral skeleton bolts, and the trail of dropped loot flying to Foxy.
const RIBBON_SCENES: PackedStringArray = [
	"res://assets/vfx/fire_trails/Fire_Trail.tscn",
	"res://assets/vfx/fire_trails/Blue_Fire_Trail.tscn",
	"res://assets/vfx/fire_trails/Green_Fire_Trail.tscn",
	"res://gameplay/inventory/loot_trail.tscn",
]
## Projectiles whose sprites exist only in flight, the loot a broken prop or a beaten enemy drops
## and Pico, who walks in once a room has loaded. Their visuals are copied without the scene, so
## no hitbox or body enters the room.
const DETACHED_VISUAL_SCENES: PackedStringArray = [
	"res://gameplay/weapons/attack scenes/bow_arrow.tscn",
	"res://gameplay/weapons/attack scenes/dagger_throw.tscn",
	"res://gameplay/combat/effects/meteor_effect.tscn",
	"res://gameplay/inventory/item_pickup.tscn",
	"res://gameplay/economy/gold_pickup.tscn",
	"res://gameplay/inventory/item_pickup_popup.tscn",
	"res://gameplay/npcs/pico/pico.tscn",
]
## Screen overlays that first appear mid-play: the hit shockwave, the glow of a full Chaos gauge,
## the red edges and white health-bar flash of taking damage, the closing iris of a void fall,
## ink in the eyes, the dizzy swirl of spores and the ink bar of a boss.
const SCREEN_EFFECT_SHADERS: Array[Shader] = [
	preload("res://core/autoload/shockwave.gdshader"),
	preload("res://gameplay/player/effects/hit_vignette.gdshader"),
	preload("res://gameplay/player/effects/low_health_vignette.gdshader"),
	preload("res://gameplay/inventory/menu/silhouette.gdshader"),
	preload("res://world/components/void_fall_iris.gdshader"),
	preload("res://gameplay/player/hud/chaos_corner_glow.gdshader"),
	preload("res://gameplay/player/hud/chaos_halo.gdshader"),
	preload("res://gameplay/player/effects/ink_overlay.gdshader"),
	preload("res://gameplay/player/effects/dizzy_swirl_overlay.gdshader"),
	preload("res://gameplay/bosses/boss_ink_mask.gdshader"),
]
## Drawing a few pixels compiles an overlay as well as covering the screen would.
const SCREEN_EFFECT_SIZE_PIXELS := Vector2(8.0, 8.0)
## Weapon effects carry small omni lights. The first one to reach a lit room material makes it
## compile an omni-light variant, so one light covering what the camera sees is drawn instead.
const WEAPON_LIGHT_RANGE_METERS := 20.0
## Every glyph a damage number can use, so none is rasterised in the middle of a fight.
const POPUP_GLYPHS := "0123456789"
## Scenes under these folders are searched for an enemy's Spine artwork.
const ENEMY_SCENE_ROOTS: PackedStringArray = [
	"res://gameplay/enemies/",
	"res://assets/spine/enemies/",
]
const SCENE_EXTENSIONS: PackedStringArray = ["tscn", "scn"]
## Only these dependencies can lead to further enemy scenes.
const WALKED_EXTENSIONS: PackedStringArray = ["tscn", "scn", "tres", "res"]
## Foxy is in every room and holds no enemy; his own effects are the PLAYER warmup.
const UNWALKED_PATHS: PackedStringArray = [BackgroundSceneLoader.SHARED_SCENE_PATH]
const HEIGHT_ABOVE_PLAYER_METERS := 0.5
## Particles start on one frame and are drawn on a later one.
const DRAWN_FRAMES := 4
## Frames one batch is shown before the next joins it. A particle batch steps on one frame and is
## drawn on the next, together with the following batch; the closing frames draw every part.
const BATCH_FRAMES := 1
## Effect parts shown together at first; WarmupBatch then grows or shrinks the batches.
const FIRST_BATCH_PARTS := 8

static var _warmed: Dictionary[Effect, bool] = {}
static var _fragments_drawn := false
## Rooms whose materials were already drawn under a weapon light.
static var _lit_rooms: Dictionary[String, bool] = {}
## Keeps compiled shaders alive: the renderer drops one when its last material is freed.
static var _materials: Dictionary[Material, bool] = {}
## Enemy effects found below each scanned file. Scene files do not change while the game runs,
## so each one is walked once, not again for every room that contains it.
static var _effects_below: Dictionary[String, Array] = {}
## Enemy scenes found below each scanned file, and the skeleton each enemy scene draws ("" for
## none). An enemy reads its skeleton only when it spawns, so a raid wave would load it mid-fight.
static var _enemy_scenes_below: Dictionary[String, PackedStringArray] = {}
static var _scene_skeletons: Dictionary[String, String] = {}
static var _warmed_skeletons: Dictionary[String, bool] = {}
## Keys of the room gimmicks already drawn, such as each storm's strike looks.
static var _warmed_sources: Dictionary[String, bool] = {}


## Foxy's effects, those of enemies the scene refers to (later raid waves too) and those of its
## destructible props that are not ready yet. `room` is the scene already in the tree.
static func find_pending(scene_path: String, room: Node) -> Array[Effect]:
	var pending: Array[Effect] = []
	if DisplayServer.get_name() == "headless":
		return pending
	if not _warmed.has(Effect.PLAYER):
		pending.append(Effect.PLAYER)
	if not _warmed.has(Effect.PLAYER_WEAPONS):
		pending.append(Effect.PLAYER_WEAPONS)
	if not _lit_rooms.has(scene_path):
		pending.append(Effect.WEAPON_LIGHT)
	if not _warmed.has(Effect.DESTRUCTIBLES) or _has_unprepared_props(room):
		pending.append(Effect.DESTRUCTIBLES)
	if not _warmed.has(Effect.CHARMS) and _owns_charm(room):
		pending.append(Effect.CHARMS)
	var scenery := room.get_tree().get_first_node_in_group(&"scenery_visibility")
	if scenery != null and scenery.call(&"needs_preparation"):
		pending.append(Effect.SCENERY)
	if not _find_unwarmed_sources(room).is_empty():
		pending.append(Effect.ROOM_SOURCES)
	if not _find_unwarmed_spines(scene_path).is_empty():
		pending.append(Effect.ENEMY_SPINES)
	for effect: Effect in _find_effects_below(scene_path, {}):
		if not _warmed.has(effect) and not pending.has(effect):
			pending.append(effect)
	return pending


## `room` must be in the tree and the screen already covered. Effects are drawn at `player`, so
## that their lights reach the room around Foxy as they do in a fight.
static func prepare(room: Node, effects: Array[Effect], player: Node3D) -> void:
	if effects.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "EffectWarmup"
	holder.process_mode = Node.PROCESS_MODE_ALWAYS
	room.add_child(holder)
	holder.global_position = player.global_position + Vector3.UP * HEIGHT_ABOVE_PLAYER_METERS
	if effects.has(Effect.DESTRUCTIBLES):
		for prop: DestructibleProp in _find_props(room):
			prop.prepare_break_effects()
	var weapon_light: OmniLight3D = null
	for effect: Effect in effects:
		_warmed[effect] = true
		var nodes: Array[Node] = []
		match effect:
			Effect.WEAPON_LIGHT:
				_lit_rooms[room.scene_file_path] = true
				weapon_light = OmniLight3D.new()
				weapon_light.omni_range = WEAPON_LIGHT_RANGE_METERS
				nodes.append(weapon_light)
			Effect.PLAYER:
				nodes = _copy_dormant_effects(player)
				for node: Node in player.find_children("*", "", true, false):
					if node.has_method(&"draw_warmup_slash"):
						node.call(&"draw_warmup_slash", holder)
			Effect.SCENERY:
				var scenery := room.get_tree().get_first_node_in_group(&"scenery_visibility")
				nodes.assign(scenery.call(&"build_warmup_visuals"))
			Effect.ENEMY_SPINES:
				nodes = _build_enemy_spines(room.scene_file_path)
			Effect.ROOM_SOURCES:
				for source: Node in _find_unwarmed_sources(room):
					var key: String = source.call(&"get_warmup_key")
					if _warmed_sources.has(key):
						continue
					_warmed_sources[key] = true
					for node: Node in source.call(&"get_warmup_visuals"):
						_strip_scripts(node)
						nodes.append(node)
			_:
				nodes = _build(effect, holder)
		for node: Node in nodes:
			holder.add_child(node)
	var parts := holder.get_children()
	if weapon_light != null:
		# The light comes first, so every later batch is drawn under it.
		parts.erase(weapon_light)
		parts.push_front(weapon_light)
	var batch := WarmupBatch.new()
	batch.size = FIRST_BATCH_PARTS
	await _draw_in_batches(parts, batch)
	# A projectile flying beyond every weapon light, such as an ordinary arrow, is drawn unlit.
	if weapon_light != null and effects.has(Effect.PLAYER_WEAPONS):
		parts.erase(weapon_light)
		weapon_light.visible = false
		await _draw_in_batches(parts, batch)
	holder.queue_free()


## Shows `parts` a few at a time, so first-time compiles are spread over frames and the loading
## screen keeps moving. Every part stays shown afterwards, and all are drawn together at the end.
## `batch` carries its size over from an earlier pass over the same parts.
static func _draw_in_batches(parts: Array[Node], batch: WarmupBatch) -> void:
	# Some parts free themselves, such as a muzzle flash that ends after a moment.
	for part: Variant in parts:
		if is_instance_valid(part):
			(part as Node).set(&"visible", false)
	var index := 0
	while index < parts.size():
		batch.start()
		for part: Variant in parts.slice(index, index + batch.size):
			if is_instance_valid(part):
				# Covers parts that are not Node3D, such as the screen overlay layer.
				(part as Node).set(&"visible", true)
				_show_and_retain(part as Node)
		index += batch.size
		for frame in BATCH_FRAMES:
			await RenderingServer.frame_post_draw
		batch.finish(BATCH_FRAMES)
	for frame in DRAWN_FRAMES:
		await RenderingServer.frame_post_draw


static func _skips_walk(target: String, walking: Dictionary) -> bool:
	return (
		not WALKED_EXTENSIONS.has(target.get_extension())
		or walking.has(target)
		or UNWALKED_PATHS.has(target)
	)


## The effects of the enemy scenes `path` leads to; an enemy scene is not walked further.
## `walking` holds the files on the current path, so a dependency cycle ends the walk.
static func _find_effects_below(path: String, walking: Dictionary) -> Array[Effect]:
	if _effects_below.has(path):
		return _effects_below[path]
	var found: Array[Effect] = []
	if ELITE_SCENES.has(path):
		found.append(Effect.ELITE_FEEDBACK)
	if ENEMY_EFFECTS.has(path):
		found.append_array(ENEMY_EFFECTS[path])
	else:
		walking[path] = true
		for dependency: String in ResourceLoader.get_dependencies(path):
			var target := _dependency_path(dependency)
			if _skips_walk(target, walking):
				continue
			for effect: Effect in _find_effects_below(target, walking):
				if not found.has(effect):
					found.append(effect)
		walking.erase(path)
	_effects_below[path] = found
	return found


## Returns detached, script-free nodes; effects with static spawners add to `holder` directly.
static func _build(effect: Effect, holder: Node3D) -> Array[Node]:
	var nodes: Array[Node] = []
	for path: String in EFFECT_SCENES.get(effect, []):
		var node := (load(path) as PackedScene).instantiate()
		_strip_scripts(node)
		nodes.append(node)
	match effect:
		Effect.VENOM_SHOT:
			for is_purple: bool in [false, true]:
				var shot := VenomPoolProjectile.new()
				shot.build_warmup_visuals()
				_strip_scripts(shot)
				nodes.append(shot)
				VenomVineVfx.spawn_muzzle_flash(
					holder, holder.global_position, Vector3.FORWARD, 0.0, is_purple
				)
			var pool := VenomAcidPool.new()
			pool.setup(null, CombatTeams.ENEMY, 1.0, 1.0, 1.0, 0.0)
			pool.build_warmup_visuals()
			_strip_scripts(pool)
			nodes.append(pool)
			VenomVineVfx.spawn_dirt_dust_burst(
				holder, "WarmupDust", holder.global_position, Vector3.UP, WARMUP_DUST_COUNT
			)
		Effect.MUSHROOM_SPORES:
			var stream := MushroomSporeStream.new()
			stream.setup({})
			stream.build_warmup_visuals()
			_strip_scripts(stream)
			nodes.append(stream)
			var great_spore := MushroomGreatSpore.new()
			great_spore.setup({})
			great_spore.build_warmup_visuals()
			_strip_scripts(great_spore)
			nodes.append(great_spore)
		Effect.MUSHROOM_CLOUD:
			var cloud := MushroomSporeCloud.new()
			cloud.setup(null, 1.0, 1.0, 1.0, 1.0, 0.0)
			cloud.build_warmup_visuals()
			_strip_scripts(cloud)
			nodes.append(cloud)
		Effect.FIREFLY_BLAST:
			nodes.append_array(FireflyVfx.build_warmup_visuals())
			var field := FireflyPollenField.new()
			field.build_warmup_visuals()
			_strip_scripts(field)
			nodes.append(field)
			var mote := FireflyEmberMote.new()
			mote.build_warmup_visuals()
			_strip_scripts(mote)
			nodes.append(mote)
		Effect.DESTRUCTIBLES:
			nodes.append_array(_build_destructible_extras(holder))
		Effect.PLAYER_WEAPONS:
			nodes.append_array(_build_hit_feedback())
			nodes.append(_build_point_preview())
			nodes.append_array(_build_ribbons())
			nodes.append_array(_copy_detached_visuals())
			nodes.append(_build_screen_effects())
			nodes.append_array(EnemyTelegraph.build_warmup_visuals())
		Effect.ELITE_CRAB:
			_build_elite_crab(holder)
		Effect.STORM_STRIKE:
			var strike := StormStrike.build_warmup_visuals(LIGHTNING_PROFILE)
			_strip_scripts(strike)
			nodes.append(strike)
		Effect.ELITE_FEEDBACK:
			var feedback := EliteFeedback.new()
			feedback.build_warmup_visuals()
			_strip_scripts(feedback)
			nodes.append(feedback)
	return nodes


## What a melee swing and its hit create from script: the trail, the impact burst, the damage
## numbers and the white flash on the struck sprite.
static func _build_hit_feedback() -> Array[Node]:
	var slash := MeleeSlashVFX.new()
	slash.build_warmup_visuals()
	_strip_scripts(slash)
	var impact: Node3D = DAGGER_IMPACT_VFX.new()
	impact.build_warmup_visuals()
	_strip_scripts(impact)
	var nodes: Array[Node] = [slash, impact]
	for scene: PackedScene in [POPUP_CONFIG.normal_scene, POPUP_CONFIG.emphasized_scene]:
		var popup := scene.instantiate() as Label3D
		_strip_scripts(popup)
		popup.text = POPUP_GLYPHS
		nodes.append(popup)
	var struck := Sprite3D.new()
	struck.texture = GradientTexture2D.new()
	var flash := ShaderMaterial.new()
	flash.shader = DAGGER_FLASH_SHADER
	flash.set_shader_parameter("sprite_texture", struck.texture)
	flash.set_shader_parameter("strength", 1.0)
	struck.material_overlay = flash
	nodes.append(struck)
	return nodes


## The ground ring a point-targeted attack (Meteor Staff) shows while aiming, built by script.
static func _build_point_preview() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.mesh = PlaneMesh.new()
	var material := ShaderMaterial.new()
	material.shader = POINT_PREVIEW_SHADER
	ring.material_override = material
	return ring


## A quad stands in for each ribbon mesh that is built only while the trail moves. The looping
## sound of a fire trail scene is dropped, as ProjectileFireTrail does.
static func _build_ribbons() -> Array[Node]:
	var nodes: Array[Node] = []
	for path: String in RIBBON_SCENES:
		var ribbon := (load(path) as PackedScene).instantiate()
		for sound: Node in ribbon.find_children("*", "AudioStreamPlayer3D", true, false):
			sound.free()
		_strip_scripts(ribbon)
		for layer: Node in ribbon.find_children("*", "MeshInstance3D", true, false):
			var visual := layer as MeshInstance3D
			if visual.mesh == null:
				visual.mesh = QuadMesh.new()
		nodes.append(ribbon)
	return nodes


static func _copy_detached_visuals() -> Array[Node]:
	var copies: Array[Node] = []
	for path: String in DETACHED_VISUAL_SCENES:
		var scene := (load(path) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "GeometryInstance3D", true, false):
			copies.append(_copy_detached(node as Node3D))
		scene.free()
	return copies


static func _build_screen_effects() -> CanvasLayer:
	var layer := CanvasLayer.new()
	for shader: Shader in SCREEN_EFFECT_SHADERS:
		var overlay := ColorRect.new()
		overlay.size = SCREEN_EFFECT_SIZE_PIXELS
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = shader
		overlay.material = material
		layer.add_child(overlay)
	return layer


## The fragment burst and the hit flash of one prop, drawn once to compile their materials.
static func _build_destructible_extras(holder: Node3D) -> Array[Node]:
	var nodes: Array[Node] = []
	if _fragments_drawn:
		return nodes
	for prop: DestructibleProp in _find_props(holder.get_parent()):
		var source := prop.fragment_source
		if not is_instance_valid(source):
			continue
		_fragments_drawn = true
		prop.preview_fragments(holder)
		var flash := source.duplicate(0) as Sprite3D
		flash.transform = Transform3D.IDENTITY
		flash.material_override = null
		var flash_material := ShaderMaterial.new()
		flash_material.shader = DestructibleProp.HIT_FLASH_SHADER
		flash_material.set_shader_parameter("sprite_texture", source.texture)
		flash_material.set_shader_parameter("strength", 1.0)
		flash.material_overlay = flash_material
		nodes.append(flash)
		break
	return nodes


## The brood ring, the red slam ring and the shell burst of an elite crab, all built by script
## and added to `holder` directly.
static func _build_elite_crab(holder: Node3D) -> void:
	CrabBroodVfx.create_marker(holder, holder.global_position, BROOD_MARKER_METERS)
	var slam := CrabBroodVfx.create_marker(holder, holder.global_position, BROOD_MARKER_METERS)
	(slam.material_override as ShaderMaterial).shader = EliteCrabCharge.SLAM_WARNING_SHADER
	# The burst frees itself after a moment and hurts no one.
	CrabBroodVfx.burst(holder, holder.global_position)


## Enemy scenes `scene_path` leads to whose skeleton has not been drawn yet.
static func _find_unwarmed_spines(scene_path: String) -> PackedStringArray:
	var unwarmed := PackedStringArray()
	for enemy_path: String in _find_enemy_scenes_below(scene_path, {}):
		if not _scene_skeletons.has(enemy_path):
			var enemy := (load(enemy_path) as PackedScene).instantiate()
			var visual := _find_spine_visual(enemy)
			_scene_skeletons[enemy_path] = visual.get_skeleton_data_path() if visual else ""
			enemy.free()
		var skeleton := _scene_skeletons[enemy_path]
		if not skeleton.is_empty() and not _warmed_skeletons.has(skeleton):
			unwarmed.append(enemy_path)
	return unwarmed


static func _build_enemy_spines(scene_path: String) -> Array[Node]:
	var nodes: Array[Node] = []
	for enemy_path: String in _find_unwarmed_spines(scene_path):
		var skeleton := _scene_skeletons[enemy_path]
		if _warmed_skeletons.has(skeleton):
			continue
		_warmed_skeletons[skeleton] = true
		var enemy := (load(enemy_path) as PackedScene).instantiate()
		var spine := _find_spine_visual(enemy).build_warmup_spine()
		enemy.free()
		if spine != null:
			nodes.append(spine)
	return nodes


static func _find_spine_visual(enemy: Node) -> EnemySpineVisual:
	for node: Node in enemy.find_children("*", "", true, false):
		if node is EnemySpineVisual:
			return node as EnemySpineVisual
	return null


static func _find_enemy_scenes_below(path: String, walking: Dictionary) -> PackedStringArray:
	if _enemy_scenes_below.has(path):
		return _enemy_scenes_below[path]
	var found := PackedStringArray()
	for root: String in ENEMY_SCENE_ROOTS:
		if path.begins_with(root) and SCENE_EXTENSIONS.has(path.get_extension()):
			found.append(path)
	walking[path] = true
	for dependency: String in ResourceLoader.get_dependencies(path):
		var target := _dependency_path(dependency)
		if _skips_walk(target, walking):
			continue
		for enemy_path: String in _find_enemy_scenes_below(target, walking):
			if not found.has(enemy_path):
				found.append(enemy_path)
	walking.erase(path)
	_enemy_scenes_below[path] = found
	return found


## Room gimmicks that build their effects by script, such as a storm or a flat tide, offer them
## through get_warmup_key() and get_warmup_visuals(); each key is drawn once per session.
static func _find_unwarmed_sources(room: Node) -> Array[Node]:
	var sources: Array[Node] = []
	for node: Node in room.find_children("*", "", true, false):
		if (
			node.has_method(&"get_warmup_visuals")
			and not _warmed_sources.has(node.call(&"get_warmup_key"))
		):
			sources.append(node)
	return sources


## Charm effects only matter once Foxy owns a charm; a new game skips their cost until then.
static func _owns_charm(room: Node) -> bool:
	var player := room.get_tree().get_first_node_in_group(&"player") as Player
	return (
		player != null
		and is_instance_valid(player.charm_registry)
		and not player.charm_registry.get_owned_ids().is_empty()
	)


static func _find_props(room: Node) -> Array[DestructibleProp]:
	var props: Array[DestructibleProp] = []
	for node: Node in room.find_children("*", "", true, false):
		if node is DestructibleProp:
			props.append(node as DestructibleProp)
	return props


static func _has_unprepared_props(room: Node) -> bool:
	for prop: DestructibleProp in _find_props(room):
		if prop.needs_break_preparation():
			return true
	return false


## Particles and hidden meshes waiting for their first use, such as the sparks and dust of Foxy
## being hit or the rings and speed lines of her dash.
static func _copy_dormant_effects(player: Node3D) -> Array[Node]:
	var copies: Array[Node] = []
	for node: Node in player.find_children("*", "GPUParticles3D", true, false):
		var particles := node as GPUParticles3D
		if particles.emitting:
			continue
		copies.append(_copy_detached(particles))
	for node: Node in player.find_children("*", "", true, false):
		if not node.has_method(&"get_warmup_meshes"):
			continue
		for mesh: MeshInstance3D in node.call(&"get_warmup_meshes"):
			copies.append(_copy_detached(mesh))
	return copies


static func _copy_detached(source: Node3D) -> Node3D:
	# No flags: a copy without scripts, signals or groups.
	var copy := source.duplicate(0) as Node3D
	copy.top_level = false
	copy.transform = Transform3D.IDENTITY
	return copy


static func _strip_scripts(node: Node) -> void:
	for child: Node in node.get_children():
		_strip_scripts(child)
	node.set_script(null)


static func _show_and_retain(node: Node) -> void:
	if node is Node3D:
		(node as Node3D).visible = true
	if node is GPUParticles3D:
		var particles := node as GPUParticles3D
		particles.one_shot = false
		particles.emitting = true
		_retain(particles.process_material)
		_retain_mesh(particles.draw_pass_1)
	elif node is CPUParticles3D:
		(node as CPUParticles3D).emitting = true
		_retain_mesh((node as CPUParticles3D).mesh)
	elif node is MeshInstance3D:
		_retain_mesh((node as MeshInstance3D).mesh)
	if node is GeometryInstance3D:
		_retain((node as GeometryInstance3D).material_override)
		_retain((node as GeometryInstance3D).material_overlay)
	elif node is CanvasItem:
		_retain((node as CanvasItem).material)
	for child: Node in node.get_children():
		_show_and_retain(child)


static func _retain_mesh(mesh: Mesh) -> void:
	if mesh == null:
		return
	for surface in mesh.get_surface_count():
		_retain(mesh.surface_get_material(surface))


static func _retain(material: Material) -> void:
	if material != null:
		_materials[material] = true


## Dependencies read as "uid://...::Type::res://path" or as a plain path.
static func _dependency_path(dependency: String) -> String:
	if not dependency.contains("::"):
		return dependency
	var fallback := dependency.get_slice("::", 2)
	if not fallback.is_empty():
		return fallback
	var uid := ResourceUID.text_to_id(dependency.get_slice("::", 0))
	return ResourceUID.get_id_path(uid) if ResourceUID.has_id(uid) else ""
