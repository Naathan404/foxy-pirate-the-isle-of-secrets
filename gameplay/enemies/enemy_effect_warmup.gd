extends RefCounted
## Draws Foxy's dormant particles, the effects of a room's enemies and the break effects of its
## destructible props once, behind the loading screen, so their shaders are compiled before a
## fight. WebGL otherwise freezes for seconds when such an effect first shows.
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
	CHARMS,
	CORAL_SKELETON,
	ELITE_CRAB,
	STORM_STRIKE,
	ROOM_SOURCES,
	ENEMY_ART,
	FIREFLY,
	ELITE_BARREL,
	LOOT_ICONS,
	MAP_PICTURES,
	MISTY_SKELETON,
}

## Effects of the scenes an enemy scene leads to are found by walking, so a scene listed here
## names its own effects and those of the scenes it is built from.
const ENEMY_EFFECTS: Dictionary[String, Array] = {
	"res://gameplay/enemies/crab/crab.tscn": [Effect.CRAB_SLAM],
	"res://gameplay/enemies/crab/elite_crab.tscn": [Effect.CRAB_SLAM, Effect.ELITE_CRAB],
	"res://gameplay/enemies/coral_skeleton/coral_skeleton.tscn": [Effect.CORAL_SKELETON],
	"res://gameplay/enemies/coral_skeleton/elite_coral_skeleton.tscn": [Effect.CORAL_SKELETON],
	"res://gameplay/enemies/misty_skeleton/misty_skeleton.tscn": [Effect.MISTY_SKELETON],
	"res://gameplay/enemies/misty_skeleton/elite_misty_skeleton.tscn": [Effect.MISTY_SKELETON],
	"res://gameplay/enemies/barrel/barrel.tscn": [Effect.BARREL_INK],
	"res://gameplay/enemies/barrel/volatile_barrel.tscn": [Effect.BARREL_INK, Effect.STORM_STRIKE],
	"res://assets/spine/enemies/Enemy_Barrel/elite_barrel.tscn":
	[Effect.BARREL_INK, Effect.ELITE_BARREL],
	"res://gameplay/enemies/hermit_crab/stormshell_hermit.tscn": [Effect.STORM_STRIKE],
	"res://gameplay/enemies/hermit_crab/giant_stormshell.tscn": [Effect.STORM_STRIKE],
	"res://gameplay/enemies/venom_vine/venom_vine.tscn": [Effect.VENOM_SHOT],
	"res://gameplay/enemies/venom_vine/elite_venom_vine.tscn": [Effect.VENOM_SHOT],
	"res://gameplay/enemies/firefly/firefly.tscn": [Effect.FIREFLY],
	# Her venom is that of a vine.
	"res://gameplay/bosses/seraphina/seraphina.tscn": [Effect.VENOM_SHOT],
	"res://gameplay/enemies/mushroom/mushroom.tscn": [Effect.MUSHROOM_CLOUD],
	"res://gameplay/enemies/mushroom/elite_mushroom.tscn":
	[Effect.MUSHROOM_SPORES, Effect.MUSHROOM_CLOUD],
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
	"res://gameplay/enemies/misty_skeleton/elite_misty_skeleton.tscn",
]
const EFFECT_SCENES: Dictionary[Effect, Array] = {
	Effect.CRAB_SLAM: ["res://gameplay/enemies/crab/crab_slam_impact.tscn"],
	Effect.DESTRUCTIBLES: ["res://world/objects/destructible_smoke.tscn"],
	Effect.PLAYER_WEAPONS:
	[
		"res://gameplay/weapons/bow_hit_particles.tscn",
		"res://gameplay/weapons/bow_wall_hit_particles.tscn",
		"res://gameplay/weapons/bow_impact_vfx.tscn",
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
## Effects that enemies create from script. The file that builds them is loaded for the first room
## that has one, because it reads the scripts of all those enemies.
const SCRIPT_BUILT_EFFECTS: Array[Effect] = [
	Effect.VENOM_SHOT,
	Effect.MUSHROOM_SPORES,
	Effect.MUSHROOM_CLOUD,
	Effect.ELITE_CRAB,
	Effect.STORM_STRIKE,
	Effect.ELITE_FEEDBACK,
	Effect.FIREFLY,
	Effect.ELITE_BARREL,
	Effect.MISTY_SKELETON,
]
const EFFECT_BUILDERS_PATH := "res://gameplay/enemies/enemy_effect_builders.gd"
const CHARM_EFFECT_WARMUP = preload("res://gameplay/charms/charm_effect_warmup.gd")
const VFX_WARMUP := preload("res://gameplay/weapons/vfx_warmup.gd")
const ARRIVAL_RENDER := preload("res://core/utils/arrival_render.gd")
const RESOURCE_DEPENDENCIES := preload("res://core/utils/resource_dependencies.gd")
const WARMUP_LIGHTING := preload("res://core/utils/warmup_lighting.gd")
const WORLD_MAP: WorldMapData = preload("res://world/world_map/world_map.tres")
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
## Every glyph a damage number can use, so none is rasterised in the middle of a fight.
const POPUP_GLYPHS := "0123456789"
## Scenes under these folders are searched for an enemy's Spine artwork.
const ENEMY_SCENE_ROOTS: PackedStringArray = [
	"res://gameplay/enemies/",
	"res://assets/spine/enemies/",
]
const ITEMS_FOLDER := "res://data/items/"
const ITEM_EXTENSION := "tres"
## An item that can lie on the ground is named by the scene of the prop, chest or altar that drops
## it, or by a file in these folders. Price lists and building costs name items too, but no room
## ever shows those.
const LOOT_SOURCE_FOLDERS: PackedStringArray = ["res://data/enemies/", "res://data/notes/"]
const SCENE_EXTENSIONS: PackedStringArray = ["tscn", "scn"]
## Only these dependencies can lead to further enemy scenes.
const WALKED_EXTENSIONS: PackedStringArray = ["tscn", "scn", "tres", "res"]
## Foxy is in every room and holds no enemy; his own effects are the PLAYER warmup.
const UNWALKED_PATHS: PackedStringArray = [BackgroundSceneLoader.SHARED_SCENE_PATH]
const HEIGHT_ABOVE_PLAYER_METERS := 0.5
## Rounds that draw every part together at the end.
const CLOSING_ROUNDS := 2
## Effect parts shown together at first; WarmupBatch then grows or shrinks the batches.
const FIRST_BATCH_PARTS := 8

## What was drawn so far under each lighting setup; see WARMUP_LIGHTING.get_setup().
static var _progress_by_setup: Dictionary[int, Progress] = {}
## The progress under the setup of the room being prepared.
static var _progress := Progress.new()
## Keeps compiled shaders alive: the renderer drops one when its last material is freed.
static var _materials: Dictionary[Material, bool] = {}
## Enemy effects found below each scanned file. Scene files do not change while the game runs,
## so each one is walked once, not again for every room that contains it.
static var _effects_below: Dictionary[String, Array] = {}
## Enemy scenes found below each scanned file, and what each is drawn with: a Spine skeleton, or
## the scene's own sprites under its path. An enemy reads its skeleton only when it spawns, so a
## raid wave would load it mid-fight.
static var _enemy_scenes_below: Dictionary[String, PackedStringArray] = {}
static var _enemy_art: Dictionary[String, String] = {}


## Foxy's effects, those of enemies the scene refers to (later raid waves too) and those of its
## destructible props that are not ready yet. `room` is the scene already in the tree.
static func find_pending(scene_path: String, room: Node) -> Array[Effect]:
	var pending: Array[Effect] = []
	if DisplayServer.get_name() == "headless":
		return pending
	_progress = _progress_by_setup.get_or_add(WARMUP_LIGHTING.get_setup(room), Progress.new())
	if not _progress.effects.has(Effect.PLAYER):
		pending.append(Effect.PLAYER)
	if not _progress.effects.has(Effect.PLAYER_WEAPONS):
		pending.append(Effect.PLAYER_WEAPONS)
	if not _progress.effects.has(Effect.DESTRUCTIBLES) or _has_unprepared_props(room):
		pending.append(Effect.DESTRUCTIBLES)
	if not _progress.effects.has(Effect.CHARMS) and _owns_charm(room):
		pending.append(Effect.CHARMS)
	var scenery := room.get_tree().get_first_node_in_group(&"scenery_visibility")
	if scenery != null and scenery.call(&"needs_preparation"):
		pending.append(Effect.SCENERY)
	if not _find_unwarmed_sources(room).is_empty():
		pending.append(Effect.ROOM_SOURCES)
	if not _find_undrawn_enemies(scene_path).is_empty():
		pending.append(Effect.ENEMY_ART)
	if not _find_unprepared_loot(scene_path).is_empty():
		pending.append(Effect.LOOT_ICONS)
	if not _find_unmeasured_map_pictures().is_empty():
		pending.append(Effect.MAP_PICTURES)
	for effect: Effect in _find_effects_below(scene_path, {}):
		if not _progress.effects.has(effect) and not pending.has(effect):
			pending.append(effect)
	return pending


## `room` must be in the tree and the screen already covered. Effects are drawn at `player`, in
## the middle of the view. See ARRIVAL_RENDER.wait_for_shaders() for `chart_msec`.
static func prepare(
	room: Node, effects: Array[Effect], player: Node3D, render: ARRIVAL_RENDER, chart_msec: int
) -> void:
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
	for effect: Effect in effects:
		await render.keep_moving()
		_progress.effects[effect] = true
		var nodes: Array[Node] = []
		match effect:
			Effect.PLAYER:
				nodes = _copy_dormant_effects(player)
				for node: Node in player.find_children("*", "", true, false):
					if node.has_method(&"draw_warmup_slash"):
						node.call(&"draw_warmup_slash", holder)
			Effect.SCENERY:
				var scenery := room.get_tree().get_first_node_in_group(&"scenery_visibility")
				nodes.assign(scenery.call(&"build_warmup_visuals"))
			Effect.ENEMY_ART:
				nodes = _build_enemy_art(room.scene_file_path)
			Effect.LOOT_ICONS:
				for item: BaseItem in _find_unprepared_loot(room.scene_file_path):
					ItemPickup.prepare_drop(item)
					await render.keep_moving()
			Effect.MAP_PICTURES:
				for picture: Texture2D in _find_unmeasured_map_pictures():
					WorldMapArt.measure_room_art(picture)
					await render.keep_moving()
			Effect.ROOM_SOURCES:
				for source: Node in _find_unwarmed_sources(room):
					var key: String = source.call(&"get_warmup_key")
					if _progress.sources.has(key):
						continue
					_progress.sources[key] = true
					nodes.append_array(_build_source(source, holder))
					await render.keep_moving()
			_:
				nodes = _build(effect, holder)
		for node: Node in nodes:
			holder.add_child(node)
		# The cover may be updated before the parts have their turn.
		for part: Node in holder.get_children():
			part.set(&"visible", false)
	var parts := holder.get_children()
	var lighting := WARMUP_LIGHTING.new(room, holder)
	await _draw_in_batches(parts, lighting, render)
	await render.wait_for_shaders(chart_msec)
	# Particles start in one frame and are drawn in a later one.
	var has_overlay := parts.any(
		func(part: Variant) -> bool: return is_instance_valid(part) and part is CanvasLayer
	)
	for closing_round in CLOSING_ROUNDS:
		await render.present()
		await lighting.draw_round(render, has_overlay)
	lighting.restore()
	holder.queue_free()


## Leaves only what can be seen of `node`: without scripts nothing acts, sounds or hurts.
static func strip_scripts(node: Node) -> void:
	for child: Node in node.get_children():
		strip_scripts(child)
	node.set_script(null)


## Shows `parts` a few at a time, so first-time compiles are spread over frames and the loading
## screen keeps moving. Every part stays shown afterwards.
static func _draw_in_batches(
	parts: Array[Node], lighting: WARMUP_LIGHTING, render: ARRIVAL_RENDER
) -> void:
	var batch := WarmupBatch.new()
	batch.size = FIRST_BATCH_PARTS
	# The new nodes hand their transforms to the renderer while this frame is processed.
	await render.present()
	var index := 0
	while index < parts.size():
		batch.start()
		var has_overlay := false
		for part: Variant in parts.slice(index, index + batch.size):
			# Some parts free themselves, such as a muzzle flash that ends after a moment.
			if is_instance_valid(part):
				# Covers parts that are not Node3D, such as the screen overlays.
				(part as Node).set(&"visible", true)
				_show_and_retain(part as Node)
				has_overlay = has_overlay or part is CanvasLayer
		index += batch.size
		if has_overlay:
			# 2D items record what they draw while a frame is processed.
			await render.present()
		await lighting.draw_round(render, has_overlay)
		batch.finish(WARMUP_LIGHTING.DRAWS_PER_ROUND)
		render.report_progress(index / float(parts.size()))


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
		for target: String in RESOURCE_DEPENDENCIES.get_paths(path):
			if _skips_walk(target, walking):
				continue
			for effect: Effect in _find_effects_below(target, walking):
				if not found.has(effect):
					found.append(effect)
		walking.erase(path)
	_effects_below[path] = found
	return found


static func _build_source(source: Node, holder: Node3D) -> Array[Node]:
	var nodes: Array[Node] = []
	for node: Node in source.call(&"get_warmup_visuals"):
		# A screen effect draws itself by script.
		if not node is CanvasLayer:
			strip_scripts(node)
		nodes.append(node)
	if source.has_method(&"spawn_warmup_effects"):
		_spawn_lasting(holder, Callable(source, &"spawn_warmup_effects"))
	return nodes


static func _build(effect: Effect, holder: Node3D) -> Array[Node]:
	var nodes: Array[Node] = []
	_spawn_lasting(holder, _collect_visuals.bind(effect, nodes))
	return nodes


## Calls `spawn` with `holder`. The effects it adds there end after a moment, and their turn to be
## drawn may come later than that, so whatever would end them is taken away.
static func _spawn_lasting(holder: Node3D, spawn: Callable) -> void:
	var first_spawned := holder.get_child_count()
	var earlier_tweens := holder.get_tree().get_processed_tweens()
	spawn.call(holder)
	for spawned: Node in holder.get_children().slice(first_spawned):
		strip_scripts(spawned)
	for tween: Tween in holder.get_tree().get_processed_tweens():
		if not earlier_tweens.has(tween):
			tween.kill()


## Fills `nodes` with detached, script-free visuals; effects with static spawners add to `holder`
## directly.
static func _collect_visuals(holder: Node3D, effect: Effect, nodes: Array[Node]) -> void:
	for path: String in EFFECT_SCENES.get(effect, []):
		var node := (load(path) as PackedScene).instantiate()
		strip_scripts(node)
		nodes.append(node)
	if effect in SCRIPT_BUILT_EFFECTS:
		nodes.append_array((load(EFFECT_BUILDERS_PATH) as GDScript).build(effect, holder))
	match effect:
		Effect.DESTRUCTIBLES:
			nodes.append_array(_build_destructible_extras(holder))
		Effect.CHARMS:
			nodes.append_array(CHARM_EFFECT_WARMUP.build(holder))
		Effect.PLAYER_WEAPONS:
			nodes.append_array(VFX_WARMUP.build_visuals())
			nodes.append(VFX_WARMUP.build_spent_arrow())
			nodes.append_array(_build_hit_feedback())
			nodes.append(_build_point_preview())
			nodes.append_array(_build_ribbons())
			nodes.append_array(_copy_detached_visuals())
			nodes.append_array(VFX_WARMUP.build_overlays())
			RewardHighlight.attach(holder, Color.WHITE)
			nodes.append_array(EnemyTelegraph.build_warmup_visuals())


## What a melee swing and its hit create from script: the trail, the impact burst, the damage
## numbers and the white flash on the struck sprite.
static func _build_hit_feedback() -> Array[Node]:
	var slash := MeleeSlashVFX.new()
	slash.build_warmup_visuals()
	strip_scripts(slash)
	var impact: Node3D = DAGGER_IMPACT_VFX.new()
	impact.build_warmup_visuals()
	strip_scripts(impact)
	var nodes: Array[Node] = [slash, impact]
	for scene: PackedScene in [POPUP_CONFIG.normal_scene, POPUP_CONFIG.emphasized_scene]:
		var popup := scene.instantiate() as Label3D
		strip_scripts(popup)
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
		strip_scripts(ribbon)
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
		copies.append_array(_copy_visuals(scene))
		for node: Node in scene.find_children("*", "Node3D", true, false):
			if node.has_method(&"build_spine"):
				copies.append(node.call(&"build_spine"))
		scene.free()
	return copies


## The fragment burst and the hit flash of one prop, drawn once to compile their materials.
static func _build_destructible_extras(holder: Node3D) -> Array[Node]:
	var nodes: Array[Node] = []
	if _progress.fragments_drawn:
		return nodes
	for prop: DestructibleProp in _find_props(holder.get_parent()):
		var source := prop.fragment_source
		if not is_instance_valid(source):
			continue
		_progress.fragments_drawn = true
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


## Enemy scenes `scene_path` leads to whose artwork has not been drawn yet. The ones a raid sends
## later are not in the room when it is revealed.
static func _find_undrawn_enemies(scene_path: String) -> PackedStringArray:
	var undrawn := PackedStringArray()
	for enemy_path: String in _find_enemy_scenes_below(scene_path, {}):
		if not _enemy_art.has(enemy_path):
			var enemy := (load(enemy_path) as PackedScene).instantiate()
			var visual := _find_spine_visual(enemy)
			_enemy_art[enemy_path] = visual.get_skeleton_data_path() if visual else enemy_path
			enemy.free()
		if not _progress.enemy_art.has(_enemy_art[enemy_path]):
			undrawn.append(enemy_path)
	return undrawn


static func _build_enemy_art(scene_path: String) -> Array[Node]:
	var nodes: Array[Node] = []
	for enemy_path: String in _find_undrawn_enemies(scene_path):
		var art := _enemy_art[enemy_path]
		if _progress.enemy_art.has(art):
			continue
		_progress.enemy_art[art] = true
		var enemy := (load(enemy_path) as PackedScene).instantiate()
		var visual := _find_spine_visual(enemy)
		if visual == null:
			nodes.append_array(_copy_visuals(enemy))
		else:
			nodes.append(visual.build_warmup_spine())
		enemy.free()
	return nodes.filter(is_instance_valid)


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
	for target: String in RESOURCE_DEPENDENCIES.get_paths(path):
		if _skips_walk(target, walking):
			continue
		for enemy_path: String in _find_enemy_scenes_below(target, walking):
			if not found.has(enemy_path):
				found.append(enemy_path)
	walking.erase(path)
	_enemy_scenes_below[path] = found
	return found


## Loot this room can drop that is not ready to appear yet.
static func _find_unprepared_loot(scene_path: String) -> Array[BaseItem]:
	var items: Array[BaseItem] = []
	for source: String in RESOURCE_DEPENDENCIES.get_all_paths(scene_path, UNWALKED_PATHS):
		if not _drops_loot(source):
			continue
		for path: String in RESOURCE_DEPENDENCIES.get_paths(source):
			if not path.begins_with(ITEMS_FOLDER) or path.get_extension() != ITEM_EXTENSION:
				continue
			var item := load(path) as BaseItem
			if item != null and not items.has(item) and not ItemPickup.is_drop_prepared(item):
				items.append(item)
	return items


static func _drops_loot(path: String) -> bool:
	if SCENE_EXTENSIONS.has(path.get_extension()):
		return true
	for folder: String in LOOT_SOURCE_FOLDERS:
		if path.begins_with(folder):
			return true
	return false


## Pictures the world map now shows that have not been measured yet.
static func _find_unmeasured_map_pictures() -> Array[Texture2D]:
	return WORLD_MAP.get_visited_room_pictures(GameManager.map_progress).filter(
		func(picture: Texture2D) -> bool: return not WorldMapArt.is_room_art_measured(picture)
	)


## Room gimmicks that build their effects by script, such as a storm or a flat tide, offer them
## through get_warmup_key() and get_warmup_visuals(); each key is drawn once per lighting setup.
## Effects that only take shape in the tree are added by spawn_warmup_effects(holder), if any.
static func _find_unwarmed_sources(room: Node) -> Array[Node]:
	var sources: Array[Node] = []
	for node: Node in room.find_children("*", "", true, false):
		if (
			node.has_method(&"get_warmup_visuals")
			and not _progress.sources.has(node.call(&"get_warmup_key"))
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


## Copies of all that `scene` can show, side by side and without the scene around them.
static func _copy_visuals(scene: Node) -> Array[Node]:
	var copies: Array[Node] = []
	for node: Node in scene.find_children("*", "GeometryInstance3D", true, false):
		copies.append(_copy_detached(node as Node3D))
	return copies


static func _copy_detached(source: Node3D) -> Node3D:
	# No flags: a copy without scripts, signals or groups.
	var copy := source.duplicate(0) as Node3D
	copy.top_level = false
	copy.transform = Transform3D.IDENTITY
	return copy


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
		(node as CPUParticles3D).one_shot = false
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


## What the loading screens drew so far under one lighting setup.
class Progress:
	extends RefCounted

	var effects: Dictionary[Effect, bool] = {}
	## Spine skeletons, and the scenes of enemies drawn without one.
	var enemy_art: Dictionary[String, bool] = {}
	## Keys of room gimmicks, such as each storm's strike looks.
	var sources: Dictionary[String, bool] = {}
	var fragments_drawn := false
