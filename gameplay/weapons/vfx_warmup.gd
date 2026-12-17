extends RefCounted
## Renders presentation shaders during the first room load, without running effect scripts.
## Keep the materials alive so later effects reuse the renderer's prepared resources.

const VIEWPORT_SIZE := Vector2i(64, 64)
const DRAWN_FRAMES := 2
## Quads of one batch are spread along this much of the orthographic view, centred on it.
const SURFACE_ROW_METERS := 3.0
const SURFACE_STEP_METERS := 0.1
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
	preload("res://gameplay/weapons/harpoon_lane.gdshader"),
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

static var _prepared := false
static var _materials: Array[ShaderMaterial] = []


static func prepare(parent: Node) -> void:
	if _prepared or DisplayServer.get_name() == "headless":
		return
	_prepared = true
	var viewport := SubViewport.new()
	viewport.size = VIEWPORT_SIZE
	viewport.own_world_3d = true
	viewport.msaa_3d = parent.get_viewport().msaa_3d
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.0
	viewport.add_child(camera)
	camera.make_current()
	var batch := WarmupBatch.new()
	var index := 0
	while index < SHADERS.size():
		var surfaces: Array[MeshInstance3D] = []
		for shader: Shader in SHADERS.slice(index, index + batch.size):
			var material := ShaderMaterial.new()
			material.shader = shader
			_materials.append(material)
			surfaces.append(_add_surface(viewport, material, surfaces.size()))
		index += surfaces.size()
		batch.start()
		# Actual draws are required; hidden nodes and resource preloads do not prepare pipelines.
		for frame in DRAWN_FRAMES:
			await RenderingServer.frame_post_draw
		batch.finish(DRAWN_FRAMES)
		for surface: MeshInstance3D in surfaces:
			surface.queue_free()
	viewport.queue_free()


## Quads of one batch sit side by side, each inside the camera's view.
static func _add_surface(viewport: SubViewport, material: Material, slot: int) -> MeshInstance3D:
	var surface := MeshInstance3D.new()
	surface.mesh = QuadMesh.new()
	var row_x := fmod(slot * SURFACE_STEP_METERS, SURFACE_ROW_METERS) - SURFACE_ROW_METERS * 0.5
	surface.position = Vector3(row_x, 0.0, -2.0)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.material_override = material
	viewport.add_child(surface)
	return surface
