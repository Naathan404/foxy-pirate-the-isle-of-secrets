class_name MistyAnchorBell
extends Node3D
## A bell hung on a broken mast (Misty rooms 41 and 10). Foxy rings it with any hit; the
## toll spreads `echo_meters` and lasts `echo_seconds`, then the bell rests `rest_seconds`.
##
## - `holds_pillars`: Sustain pillars in range stop burning down during the echo, so Foxy
##   can light all of them before the first goes dark (room 41).
## - `stun_seconds` > 0: enemies in range are stunned once by the toll (room 10).
## - `rung_flag`: story flag set the first time it rings. `needs_flag`: the bell lies sunk
##   and silent until that flag is set (room 10 hears the bell of room 41).
## - `hint_after_fades` > 0: until Foxy first rings it, every that many times a held pillar
##   goes dark the bell sways and glows softly on its own, so a player stuck on pillars that
##   burn out too fast notices it.

const RING_SWING_DEGREES := 18.0
const RING_SWING_SECONDS := 0.18
const SUNK_DEPTH_METERS := 1.4
const RISE_SECONDS := 1.2
const BODY_RADIUS_METERS := 0.6
const BODY_HEIGHT_METERS := 2.4
const HINT_SWING_SCALE := 0.5
const HINT_GLOW_SCALE := 0.5

@export_range(1.0, 40.0, 0.5, "suffix:m") var echo_meters: float = 18.0
@export_range(0.5, 20.0, 0.5, "suffix:s") var echo_seconds: float = 6.0
@export_range(0.0, 30.0, 0.5, "suffix:s") var rest_seconds: float = 4.0
@export var holds_pillars := true
@export_range(0.0, 5.0, 0.1, "suffix:s") var stun_seconds: float = 0.0
@export var rung_flag: StringName
@export var needs_flag: StringName
@export var ring_color := Color(0.75, 0.85, 1.0, 0.45)
@export_range(0, 10) var hint_after_fades: int = 2
## Shown on `Visual` while the bell swings. Same frame as the still bell.
@export var ringing_texture: Texture2D

var _rest_left := 0.0
var _awake := true
var _visual: Node3D
var _hurt_box: HurtBox
var _rung := false
var _fades := 0


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Node3D
	_build()
	if not needs_flag.is_empty() and not _has_flag(needs_flag):
		_awake = false
		if _visual != null:
			_visual.position.y = -SUNK_DEPTH_METERS
		_hurt_box.monitorable = false
	if holds_pillars and hint_after_fades > 0:
		_watch_pillars.call_deferred()


func is_awake() -> bool:
	return _awake


func is_resting() -> bool:
	return _rest_left > 0.0


func receive_damage(damage: DamageContext) -> float:
	if not _awake or _rest_left > 0.0:
		return 0.0
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	ring()
	return 0.0


func ring() -> void:
	_rung = true
	_rest_left = echo_seconds + rest_seconds
	if not rung_flag.is_empty():
		var manager := get_node_or_null("/root/GameManager")
		if manager != null and manager.has_method("set_story_flag"):
			manager.call("set_story_flag", rung_flag)
	var room := get_tree().current_scene
	for node: Node in room.find_children("*", "MistySustainPillar", true, false):
		var pillar := node as MistySustainPillar
		if holds_pillars and pillar != null and _in_range(pillar):
			pillar.hold(echo_seconds)
	if stun_seconds > 0.0:
		for node: Node in get_tree().get_nodes_in_group(&"enemy"):
			var enemy := node as EnemyBase
			if enemy != null and not enemy.dead and _in_range(enemy):
				enemy.apply_charm_stun(stun_seconds)
	_swing()
	_pulse()


func _watch_pillars() -> void:
	for node: Node in get_tree().current_scene.find_children("*", "MistySustainPillar", true, false):
		var pillar := node as MistySustainPillar
		if pillar != null and _in_range(pillar):
			pillar.lit_changed.connect(_on_pillar_lit_changed)


func _on_pillar_lit_changed(lit: bool) -> void:
	if lit or _rung or not _awake or _rest_left > 0.0:
		return
	_fades += 1
	if _fades % hint_after_fades == 0:
		_swing(HINT_SWING_SCALE)
		_pulse(HINT_GLOW_SCALE)


func _physics_process(delta: float) -> void:
	if not _awake:
		if _has_flag(needs_flag):
			_wake()
		return
	_rest_left = maxf(_rest_left - delta, 0.0)


func _wake() -> void:
	_awake = true
	_hurt_box.monitorable = true
	if _visual != null:
		create_tween().tween_property(_visual, "position:y", 0.0, RISE_SECONDS)


func _in_range(node: Node3D) -> bool:
	var offset := node.global_position - global_position
	return Vector2(offset.x, offset.z).length() <= echo_meters


func _has_flag(flag: StringName) -> bool:
	var manager := get_node_or_null("/root/GameManager")
	return manager != null and manager.has_method("has_story_flag") and manager.call(
		"has_story_flag", flag
	)


func _swing(strength: float = 1.0) -> void:
	if _visual == null:
		return
	if _visual is Sprite3D and ringing_texture != null:
		# The art swings the bell itself; the mast stays upright.
		var sprite := _visual as Sprite3D
		var still := sprite.texture
		sprite.texture = ringing_texture
		var back := create_tween()
		back.tween_interval(RING_SWING_SECONDS * 4.0 * strength)
		back.tween_property(sprite, "texture", still, 0.0)
		return
	var tween := create_tween()
	for side: float in [1.0, -1.0, 0.5, 0.0]:
		tween.tween_property(
			_visual, "rotation:z", deg_to_rad(RING_SWING_DEGREES * side * strength), RING_SWING_SECONDS
		)


## A ring of light runs out over the ground to the edge of the echo.
func _pulse(strength: float = 1.0) -> void:
	var ring_mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = ring_color
	material.albedo_color.a *= strength
	torus.material = material
	ring_mesh.mesh = torus
	ring_mesh.position.y = 0.1
	ring_mesh.scale = Vector3(1.0, 0.05, 1.0)
	add_child(ring_mesh)
	var tween := create_tween().set_parallel()
	var reach := echo_meters * strength
	tween.tween_property(ring_mesh, "scale", Vector3(reach, 0.05, reach), 0.9)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.9)
	tween.chain().tween_callback(ring_mesh.queue_free)


func _build() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = BODY_RADIUS_METERS
	cylinder.height = BODY_HEIGHT_METERS
	shape.shape = cylinder
	shape.position.y = BODY_HEIGHT_METERS * 0.5
	body.add_child(shape)
	add_child(body)
	# Melee and arrows look for enemy hurt boxes.
	_hurt_box = HurtBox.new()
	_hurt_box.actor = self
	_hurt_box.team = CombatTeams.NONE
	_hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	_hurt_box.collision_mask = 0
	_hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, BODY_HEIGHT_METERS, 1.6)
	hurt_shape.shape = box
	hurt_shape.position.y = BODY_HEIGHT_METERS * 0.5
	_hurt_box.add_child(hurt_shape)
	add_child(_hurt_box)
