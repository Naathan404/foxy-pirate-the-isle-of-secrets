class_name SeraphinaEffectPrewarm
extends Node3D
## Prewarms Seraphina's shaders, mist, sparks, pools, shockwave and phase banner.

const VEIN_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_venom_veins.gdshader")
const BODY_SCALE_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_body_scale.gdshader")
const PLAIN_SHADERS: Array[Shader] = [
	preload("res://gameplay/bosses/seraphina/seraphina_shed_skin.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_ground_cracks.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_swing_trail.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_cursed_root.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_burrow_hole.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_shed_mist.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_gaze_beam.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_gaze_mark.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_tail_outline.gdshader"),
	preload("res://gameplay/bosses/seraphina/seraphina_venom_sac.gdshader"),
]
const BANNER_SCENE := preload("res://gameplay/bosses/boss_phase_banner.tscn")
const ACID_POOL_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_acid_pool.gd")
const THORN_RING_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_thorn_ring.gd")
const SHOCKWAVE_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_shockwave.gd")
const TUNIC_TEXTURE := preload("res://assets/sprites/bosses/seraphina_v2/rig/tunic.png")

const PHASE3_BANNER_TITLE_KEY := &"SERAPHINA_PHASE3_BANNER_TITLE"
const PHASE3_BANNER_SUBTITLE_KEY := &"SERAPHINA_PHASE3_BANNER_SUBTITLE"
const WARM_FRAMES := 10
const HIDDEN_DEPTH_METERS := 2.5
const WORLD_SCALE := 0.02
const SCREEN_ALPHA := 0.004
const BANNER_LAYER := 12
const PLAYER_GROUP := &"player"

var _frames_left := WARM_FRAMES
var _world: Node3D


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world = Node3D.new()
	_world.scale = Vector3.ONE * WORLD_SCALE
	add_child(_world)


func _process(_delta: float) -> void:
	if not is_instance_valid(_world):
		queue_free()
		return
	_follow_player()
	if _frames_left == WARM_FRAMES:
		_warm_all()
	_frames_left -= 1
	if _frames_left <= 0:
		queue_free()


func _follow_player() -> void:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if player != null:
		_world.global_position = player.global_position + Vector3.DOWN * HIDDEN_DEPTH_METERS


func _warm_all() -> void:
	_warm_vein_shader()
	_warm_body_scale_shader()
	_warm_plain_shaders()
	_warm_shockwave()
	SeraphinaCombatVfx.spawn_slam_impact(_world, _world.global_position, Vector3.UP)
	_warm_venom_pool()
	_warm_thorn_ring()
	_warm_banner()


func _warm_body_scale_shader() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = BODY_SCALE_SHADER
	var mesh := MeshInstance3D.new()
	mesh.mesh = QuadMesh.new()
	mesh.material_override = mat
	_world.add_child(mesh)


func _warm_vein_shader() -> void:
	var sprite := Sprite3D.new()
	sprite.texture = TUNIC_TEXTURE
	var mat := ShaderMaterial.new()
	mat.shader = VEIN_SHADER
	mat.set_shader_parameter(&"albedo_texture", TUNIC_TEXTURE)
	mat.set_shader_parameter(&"phase_glow_strength", 1.2)
	mat.set_shader_parameter(&"vein_color", Color(1.0, 0.2, 0.25, 1.0))
	sprite.material_override = mat
	_world.add_child(sprite)


func _warm_plain_shaders() -> void:
	for shader: Shader in PLAIN_SHADERS:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		var mesh := MeshInstance3D.new()
		mesh.mesh = QuadMesh.new()
		mesh.material_override = mat
		_world.add_child(mesh)


func _warm_shockwave() -> void:
	var wave := SHOCKWAVE_SCRIPT.new() as SeraphinaShockwave
	wave.setup(self, Vector3.ZERO, 0.4, 1.0, 0.2, 0.0)
	_world.add_child(wave)


func _warm_venom_pool() -> void:
	var pool := ACID_POOL_SCRIPT.new() as VenomAcidPool
	pool.position = Vector3.ZERO
	pool.setup(self, CombatTeams.ENEMY, 0.5, 0.35, 0.5, 0.0)
	_world.add_child(pool)


func _warm_thorn_ring() -> void:
	var ring := THORN_RING_SCRIPT.new() as SeraphinaThornRing
	_world.add_child(ring)
	ring.begin_progressive_ring(self, Vector3.ZERO, 1.0, 0.5, 2, [], true)
	ring.erupt_near_angle(0.0, PackedVector3Array(), PI)


func _warm_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = BANNER_LAYER
	add_child(layer)
	var banner := BANNER_SCENE.instantiate()
	layer.add_child(banner)
	var sample_text := "%s %s" % [tr(PHASE3_BANNER_TITLE_KEY), tr(PHASE3_BANNER_SUBTITLE_KEY)]
	banner.prewarm(sample_text, SCREEN_ALPHA)
