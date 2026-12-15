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
}

const ENEMY_EFFECTS: Dictionary[String, Effect] = {
	"res://gameplay/enemies/crab/crab.tscn": Effect.CRAB_SLAM,
	"res://gameplay/enemies/crab/elite_crab.tscn": Effect.CRAB_SLAM,
	"res://gameplay/enemies/coral_skeleton/coral_skeleton.tscn": Effect.CORAL_SKELETON,
	"res://gameplay/enemies/coral_skeleton/elite_coral_skeleton.tscn": Effect.CORAL_SKELETON,
	"res://gameplay/enemies/barrel/barrel.tscn": Effect.BARREL_INK,
	"res://assets/spine/enemies/Enemy_Barrel/elite_barrel.tscn": Effect.BARREL_INK,
	"res://gameplay/enemies/venom_vine/venom_vine.tscn": Effect.VENOM_SHOT,
	"res://gameplay/enemies/venom_vine/elite_venom_vine.tscn": Effect.VENOM_SHOT,
	"res://gameplay/enemies/mushroom/elite_mushroom.tscn": Effect.MUSHROOM_SPORES,
	"res://world/gimmick/raid/ground_burst_effect.tscn": Effect.RAID_BURST,
	"res://world/gimmick/flat_tide/flat_tide_spawn_effect.tscn": Effect.FLAT_TIDE,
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
## Projectiles whose sprites exist only in flight. The sprites are copied without the scene, so
## no hitbox enters the room.
const PROJECTILE_SCENES: PackedStringArray = [
	"res://gameplay/weapons/attack scenes/bow_arrow.tscn",
	"res://gameplay/weapons/attack scenes/dagger_throw.tscn",
	"res://gameplay/combat/effects/meteor_effect.tscn",
]
## Screen overlays that first appear mid-play: the hit shockwave, the glow of a full Chaos gauge,
## the red edges and white health-bar flash of taking damage and the closing iris of a void fall.
const SCREEN_EFFECT_SHADERS: Array[Shader] = [
	preload("res://core/autoload/shockwave.gdshader"),
	preload("res://gameplay/player/effects/hit_vignette.gdshader"),
	preload("res://gameplay/player/effects/low_health_vignette.gdshader"),
	preload("res://gameplay/inventory/menu/silhouette.gdshader"),
	preload("res://world/components/void_fall_iris.gdshader"),
	preload("res://gameplay/player/hud/chaos_corner_glow.gdshader"),
	preload("res://gameplay/player/hud/chaos_halo.gdshader"),
]
## Drawing a few pixels compiles an overlay as well as covering the screen would.
const SCREEN_EFFECT_SIZE_PIXELS := Vector2(8.0, 8.0)
## Weapon effects carry small omni lights. The first one to reach a lit room material makes it
## compile an omni-light variant, so one light covering what the camera sees is drawn instead.
const WEAPON_LIGHT_RANGE_METERS := 20.0
## Every glyph a damage number can use, so none is rasterised in the middle of a fight.
const POPUP_GLYPHS := "0123456789"
## Only these dependencies can lead to further enemy scenes.
const WALKED_EXTENSIONS: PackedStringArray = ["tscn", "scn", "tres", "res"]
const HEIGHT_ABOVE_PLAYER_METERS := 0.5
## Particles start on one frame and are drawn on a later one.
const DRAWN_FRAMES := 4

static var _warmed: Dictionary[Effect, bool] = {}
static var _fragments_drawn := false
## Rooms whose materials were already drawn under a weapon light.
static var _lit_rooms: Dictionary[String, bool] = {}
## Keeps compiled shaders alive: the renderer drops one when its last material is freed.
static var _materials: Dictionary[Material, bool] = {}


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
	var visited: Dictionary[String, bool] = {}
	var queue: Array[String] = [scene_path]
	while not queue.is_empty():
		var path: String = queue.pop_back()
		if visited.has(path):
			continue
		visited[path] = true
		if (
			ELITE_SCENES.has(path)
			and not _warmed.has(Effect.ELITE_FEEDBACK)
			and not pending.has(Effect.ELITE_FEEDBACK)
		):
			pending.append(Effect.ELITE_FEEDBACK)
		if ENEMY_EFFECTS.has(path):
			var effect := ENEMY_EFFECTS[path]
			if not _warmed.has(effect) and not pending.has(effect):
				pending.append(effect)
			continue
		for dependency: String in ResourceLoader.get_dependencies(path):
			var target := _dependency_path(dependency)
			if WALKED_EXTENSIONS.has(target.get_extension()):
				queue.append(target)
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
			_:
				nodes = _build(effect, holder)
		for node: Node in nodes:
			holder.add_child(node)
	_show_and_retain(holder)
	for frame in DRAWN_FRAMES:
		await RenderingServer.frame_post_draw
	# A projectile flying beyond every weapon light, such as an ordinary arrow, is drawn unlit.
	if weapon_light != null and effects.has(Effect.PLAYER_WEAPONS):
		weapon_light.visible = false
		for frame in DRAWN_FRAMES:
			await RenderingServer.frame_post_draw
	holder.queue_free()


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
		Effect.DESTRUCTIBLES:
			nodes.append_array(_build_destructible_extras(holder))
		Effect.PLAYER_WEAPONS:
			nodes.append_array(_build_hit_feedback())
			nodes.append(_build_point_preview())
			nodes.append_array(_build_ribbons())
			nodes.append_array(_copy_projectile_sprites())
			nodes.append(_build_screen_effects())
			nodes.append_array(EnemyTelegraph.build_warmup_visuals())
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


static func _copy_projectile_sprites() -> Array[Node]:
	var copies: Array[Node] = []
	for path: String in PROJECTILE_SCENES:
		var projectile := (load(path) as PackedScene).instantiate()
		for sprite: Node in projectile.find_children("*", "SpriteBase3D", true, false):
			copies.append(_copy_detached(sprite as Node3D))
		projectile.free()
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
