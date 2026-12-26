extends RefCounted
## One quad for each shader of the weapon, charm, waystone and elite effects, which first show in
## the middle of play. The effect warmup draws them inside the room: the renderer compiles a
## shader again for each kind of lighting and glow, so a separate world would prepare variants
## that no room uses.

## Retain the scene outside its own script to avoid a scene/script reference cycle.
## CharmVfx.spawn's load() then reuses the resource cache between separate bursts.
const CHARM_VFX_SCENE: PackedScene = preload("res://gameplay/charms/active/charm_vfx.tscn")
const SHADERS: Array[Shader] = [
	preload("res://gameplay/weapons/shotgun_fx.gdshader"),
	preload("res://gameplay/weapons/bow_energy.gdshader"),
	preload("res://gameplay/weapons/dagger_energy.gdshader"),
	preload("res://gameplay/weapons/dagger_hit_flash.gdshader"),
	preload("res://gameplay/weapons/dagger_slash_overlay.gdshader"),
	preload("res://gameplay/weapons/harpoon_electric.gdshader"),
	preload("res://gameplay/weapons/weapon_smear.gdshader"),
	preload("res://gameplay/player/held_weapon_depth.gdshader"),
	preload("res://gameplay/weapons/harpoon_star_blade.gdshader"),
	preload("res://gameplay/weapons/harpoon_star_bolt.gdshader"),
	preload("res://gameplay/weapons/harpoon_star_dome.gdshader"),
	preload("res://gameplay/weapons/harpoon_star_ground.gdshader"),
	preload("res://gameplay/charms/active/charm_energy.gdshader"),
	preload("res://gameplay/charms/active/charm_blast_ground.gdshader"),
	preload("res://gameplay/charms/active/charm_blast_sprite.gdshader"),
	preload("res://gameplay/charms/active/charm_sprite_vfx.gdshader"),
	preload("res://gameplay/charms/active/devil_contract_aura.gdshader"),
	preload("res://gameplay/charms/active/glacial_crystal.gdshader"),
	preload("res://gameplay/charms/active/kraken_fissure.gdshader"),
	preload("res://gameplay/charms/active/kraken_tentacle.gdshader"),
	preload("res://gameplay/charms/active/tide_chain.gdshader"),
	preload("res://gameplay/charms/active/tide_ribbon.gdshader"),
	preload("res://gameplay/charms/active/tide_ripple.gdshader"),
	preload("res://gameplay/charms/active/tide_splash.gdshader"),
	preload("res://gameplay/buildings/waystone_seal.gdshader"),
	preload("res://gameplay/buildings/waystone_column.gdshader"),
	preload("res://gameplay/enemies/elite_ember.gdshader"),
	preload("res://gameplay/enemies/elite_sprite_glow.gdshader"),
]
## Flattens an icon in the journal, and Foxy's round gauges when their value drops.
const SILHOUETTE_SHADER: Shader = preload("res://gameplay/inventory/menu/silhouette.gdshader")
## Looks of screens and overlays that first open or flash in the middle of play.
const OVERLAY_SHADERS: Array[Shader] = [
	preload("res://core/autoload/shockwave.gdshader"),
	preload("res://gameplay/player/effects/hit_vignette.gdshader"),
	preload("res://gameplay/player/effects/low_health_vignette.gdshader"),
	preload("res://gameplay/player/effects/ink_overlay.gdshader"),
	preload("res://gameplay/player/effects/dizzy_swirl_overlay.gdshader"),
	preload("res://gameplay/player/effects/combat_speed_lines.gdshader"),
	preload("res://gameplay/player/effects/death_grayscale.gdshader"),
	preload("res://gameplay/player/hud/chaos_corner_glow.gdshader"),
	preload("res://gameplay/player/hud/chaos_halo.gdshader"),
	preload("res://world/components/void_fall_iris.gdshader"),
	preload("res://world/gimmick/progression/tide_pearl_veil.gdshader"),
	preload("res://gameplay/weapons/harpoon_speed_lines.gdshader"),
	preload("res://gameplay/weapons/harpoon_time_veil.gdshader"),
	preload("res://gameplay/weapons/shotgun_screen_dim.gdshader"),
	preload("res://gameplay/weapons/blueprints/blueprint_paper.gdshader"),
	preload("res://gameplay/weapons/blueprints/blueprint_veil.gdshader"),
	preload("res://gameplay/bosses/boss_ink_mask.gdshader"),
	preload("res://gameplay/bosses/boss_phase_mist.gdshader"),
	preload("res://gameplay/charms/progression/charm_gift_focus.gdshader"),
	preload("res://gameplay/charms/progression/charm_unlock_veil.gdshader"),
	preload("res://gameplay/inventory/menu/ink_reveal.gdshader"),
	SILHOUETTE_SHADER,
	preload("res://gameplay/inventory/menu/icon_glow.gdshader"),
	preload("res://gameplay/forge/weapon_heat.gdshader"),
	preload("res://gameplay/croak/croak_ink.gdshader"),
	preload("res://gameplay/croak/croak_recolor.gdshader"),
	preload("res://gameplay/save/rest_reverie.gdshader"),
	preload("res://ui/world_map/world_map_sea.gdshader"),
	preload("res://ui/main_menu/title_shimmer.gdshader"),
]
## The journal pages, which stretch their paper: a variant of its own.
const PAPER_SHADER: Shader = preload("res://gameplay/inventory/menu/paper_round_corners.gdshader")
const ARROW_SCENE_PATH := "res://gameplay/weapons/attack scenes/bow_arrow.tscn"
const PROJECTILE_SPRITE_PATH := ^"Sprite3D"
## Drawing a few pixels compiles an overlay as well as covering the screen would.
const OVERLAY_SIZE_PIXELS := Vector2(8.0, 8.0)


## One of each overlay, in a corner of the screen, each on a layer of its own.
static func build_overlays() -> Array[Node]:
	var items: Array[CanvasItem] = []
	for shader: Shader in OVERLAY_SHADERS:
		items.append(_make_overlay(_make_material(shader)))
	# The sparkles of menus and rewards add their light to what is behind them.
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	items.append(_make_overlay(additive))
	# Stretched frames and 2D particles are variants of the shader that draws plain UI, first
	# needed by an interaction prompt and by the sparks of a title card.
	for material: ShaderMaterial in [null, _make_material(PAPER_SHADER)]:
		var stretched_frame := NinePatchRect.new()
		stretched_frame.texture = GradientTexture2D.new()
		stretched_frame.size = OVERLAY_SIZE_PIXELS
		stretched_frame.material = material
		items.append(stretched_frame)
	items.append(CPUParticles2D.new())
	# A round gauge is a polygon, not a rectangle: a variant again.
	var gauge := TextureProgressBar.new()
	gauge.texture_progress = GradientTexture2D.new()
	gauge.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	gauge.value = gauge.max_value * 0.5
	gauge.material = _make_material(SILHOUETTE_SHADER)
	items.append(gauge)
	var layers: Array[Node] = []
	for item: CanvasItem in items:
		var layer := CanvasLayer.new()
		layer.add_child(item)
		layers.append(layer)
	return layers


static func build_visuals() -> Array[Node]:
	var quads: Array[Node] = []
	var mesh := QuadMesh.new()
	for shader: Shader in SHADERS:
		var quad := MeshInstance3D.new()
		quad.mesh = mesh
		quad.material_override = _make_material(shader)
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		quads.append(quad)
	return quads


## An arrow fades out once it stuck in a wall or flew its whole way, which takes a shader that
## the flying one does not use.
static func build_spent_arrow() -> Sprite3D:
	var arrow := copy_projectile_sprite(ARROW_SCENE_PATH)
	arrow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	return arrow


## The sprite of a projectile without its scene, so no hitbox enters the room.
static func copy_projectile_sprite(scene_path: String) -> Sprite3D:
	var projectile := (load(scene_path) as PackedScene).instantiate()
	# No flags: a copy without scripts, signals or groups.
	var sprite := projectile.get_node(PROJECTILE_SPRITE_PATH).duplicate(0) as Sprite3D
	projectile.free()
	sprite.transform = Transform3D.IDENTITY
	return sprite


static func _make_overlay(material: Material) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.size = OVERLAY_SIZE_PIXELS
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.material = material
	return overlay


static func _make_material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
