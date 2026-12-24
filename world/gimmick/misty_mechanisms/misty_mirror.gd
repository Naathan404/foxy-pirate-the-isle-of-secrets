class_name MistyMirror
extends Node3D
## A mirror on a stone pedestal (Misty room 40). Each hit from Foxy turns it 45°; blows that
## follow the last one within `HIT_PAUSE_SECONDS` (the rest of a combo) do not turn it again.
## The mirror line lies at `step` × 45° in the ground plane (0 = along +X, 90 = along +Z); a
## beam that meets it reflects off that line, or passes straight on when it runs along it.

signal turned

const STEPS := 8
## A dagger combo lands a blow about every 0.34 s: a longer pause marks a new, deliberate hit.
const HIT_PAUSE_SECONDS := 0.45
const BODY_RADIUS_METERS := 0.5
const BODY_HEIGHT_METERS := 1.8
const TURN_SECONDS := 0.15

@export_range(0, 7) var step: int = 0
## One picture per step, in order (0°, 45°, ... 315°). Same frame size.
@export var step_textures: Array[Texture2D] = []

var _visual: Sprite3D
var _last_blow_msec := -1000000
var _direction_mark: MeshInstance3D


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Sprite3D
	_build()
	_build_direction_mark()
	_show_step()


## Unit direction of the mirror line in the ground plane.
func line_direction() -> Vector3:
	var angle := deg_to_rad(step * 45.0)
	return Vector3(cos(angle), 0.0, sin(angle))


## `direction` reflected off the mirror line.
func reflect(direction: Vector3) -> Vector3:
	var line := line_direction()
	var reflected := line * (2.0 * direction.dot(line)) - direction
	return Vector3(snappedf(reflected.x, 0.001), 0.0, snappedf(reflected.z, 0.001)).normalized()


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	if not _is_fresh_blow():
		return 0.0
	step = (step + 1) % STEPS
	_show_step()
	if _visual != null:
		var nudge := create_tween()
		nudge.tween_property(_visual, "position:y", 0.08, TURN_SECONDS * 0.5)
		nudge.tween_property(_visual, "position:y", 0.0, TURN_SECONDS * 0.5)
	turned.emit()
	return 0.0


func _show_step() -> void:
	var heading := line_direction()
	_direction_mark.rotation.y = -atan2(heading.z, heading.x)
	if _visual != null and step < step_textures.size() and step_textures[step] != null:
		_visual.texture = step_textures[step]


func _build_direction_mark() -> void:
	_direction_mark = MeshInstance3D.new()
	var strip := BoxMesh.new()
	strip.size = Vector3(2.5, 0.03, 0.15)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.88, 0.75, 0.48)
	strip.material = material
	_direction_mark.mesh = strip
	_direction_mark.position.y = 0.08
	add_child(_direction_mark)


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
	var hurt_box := HurtBox.new()
	hurt_box.actor = self
	hurt_box.team = CombatTeams.NONE
	hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, BODY_HEIGHT_METERS, 1.4)
	hurt_shape.shape = box
	hurt_shape.position.y = BODY_HEIGHT_METERS * 0.5
	hurt_box.add_child(hurt_shape)
	add_child(hurt_box)


## True when this blow comes after a pause, not as the rest of a combo.
func _is_fresh_blow() -> bool:
	var now := Time.get_ticks_msec()
	var fresh := now - _last_blow_msec >= int(HIT_PAUSE_SECONDS * 1000.0)
	_last_blow_msec = now
	return fresh
