class_name SeraphinaEffectPrewarm
extends Node3D
## Offers what Seraphina's moves show to the loading screen, which draws it once behind its cover,
## so that no shader or glyph is built in the middle of the fight.

const VEIN_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_venom_veins.gdshader")
## Shaders of meshes that a move builds when it starts.
const PLAIN_SHADERS: Array[Shader] = [
	preload("res://gameplay/bosses/seraphina/seraphina_body_scale.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_shed_skin.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_ground_cracks.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_swing_trail.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_cursed_root.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_burrow_hole.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_shed_mist.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_gaze_beam.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_gaze_mark.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_tail_outline.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_tail_shadow.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_venom_sac.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_clear_wave.gdshader"),
]
const BANNER_SCENE := preload("res://gameplay/bosses/boss_phase_banner.tscn")
const TUNIC_TEXTURE := preload("res://assets/sprites/bosses/seraphina_v2/rig/tunic.png")

const WARMUP_KEY := "seraphina_fight"
const BANNER_SUBTITLE_KEYS: PackedStringArray = [
	"SERAPHINA_PHASE2_BANNER_SUBTITLE",
	"SERAPHINA_PHASE3_BANNER_SUBTITLE",
]


## Read by the loading screen's effect warmup.
func get_warmup_key() -> String:
	return WARMUP_KEY


func get_warmup_visuals() -> Array[Node]:
	var visuals: Array[Node] = [_build_banner(), _build_veins()]
	var mesh := QuadMesh.new()
	for shader: Shader in PLAIN_SHADERS:
		var material := ShaderMaterial.new()
		material.shader = shader
		var quad := MeshInstance3D.new()
		quad.mesh = mesh
		quad.material_override = material
		visuals.append(quad)
	return visuals


## The mist and sparks of a blow only take shape in the tree. They hurt nobody.
func spawn_warmup_effects(holder: Node3D) -> void:
	SeraphinaCombatVfx.spawn_slam_impact(holder, holder.global_position, Vector3.UP)


func _build_banner() -> CanvasLayer:
	var layer := CanvasLayer.new()
	var banner := BANNER_SCENE.instantiate()
	banner.prewarm(BANNER_SUBTITLE_KEYS)
	layer.add_child(banner)
	return layer


func _build_veins() -> Sprite3D:
	var material := ShaderMaterial.new()
	material.shader = VEIN_SHADER
	material.set_shader_parameter(&"albedo_texture", TUNIC_TEXTURE)
	var sprite := Sprite3D.new()
	sprite.texture = TUNIC_TEXTURE
	sprite.material_override = material
	return sprite
