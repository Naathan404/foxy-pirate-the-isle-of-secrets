class_name MistyRootWall
extends MistyRhythmZone
## A row of giant roots that rises and sinks on a beat (Misty room 17). While up it is a wall:
## it blocks Foxy, enemies and shots. Rising, it shoves whoever stands on it to the nearer side,
## without harm. A hit on the roots while they are down keeps them down for `hold_seconds`.
## The row runs along local Z; `box_size.x` is its thickness.

const SHOVE_CLEARANCE_METERS := 0.7
const RISE_SECONDS := 0.35
const WAIT_PROMPT := "MISTY_17_ROOTS_UP"
const RISING_PROMPT := "MISTY_17_ROOTS_RISING"
const PINNED_COLOR := Color(0.62, 1.0, 0.74)

@export var texture: Texture2D
@export_range(0.001, 0.05, 0.0001) var sprite_pixel_size: float = 0.0107
@export_range(0.5, 6.0, 0.1, "suffix:m") var sprite_spacing_meters: float = 2.4
@export_range(0.0, 30.0, 0.5, "suffix:s") var hold_seconds: float = 5.0

@export var pinned_flag: StringName

var _body_shape: CollisionShape3D
var _hurt_box: HurtBox
var _roots: Node3D
var _hold_left := 0.0

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	trigger = Trigger.PERIODIC
	_build_wall()
	super()


## Hits on the roots while they are down pin them for a while (the puzzle's help).
func receive_damage(damage: DamageContext) -> float:
	if phase == Phase.ACTIVE or damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	# One swing strikes on every physics frame; only the first pins the roots down.
	if _hold_left <= 0.0:
		_cue.count_use()
	_hold_left = hold_seconds
	hold_rest(hold_seconds)
	if not pinned_flag.is_empty():
		get_node("/root/GameManager").set_story_flag(pinned_flag)
	return 0.0


func _physics_process(delta: float) -> void:
	_hold_left = maxf(0.0, _hold_left - delta)
	super(delta)
	if _hold_left > 0.0:
		_cue.dial(_hold_left / hold_seconds, PINNED_COLOR)


func _refresh_cue() -> void:
	match phase:
		Phase.REST:
			_cue.reset()
		Phase.WARNING:
			_cue.block(RISING_PROMPT)
		Phase.ACTIVE:
			_cue.block(WAIT_PROMPT)


func _on_phase(new_phase: MistyRhythmZone.Phase) -> void:
	var up := new_phase == Phase.ACTIVE
	_refresh_cue()
	if up:
		_shove_out()
	_body_shape.set_deferred("disabled", not up)
	var tween := create_tween()
	tween.tween_property(_roots, "position:y", 0.0 if up else -sprite_height(), RISE_SECONDS)


func sprite_height() -> float:
	return texture.get_height() * sprite_pixel_size if texture != null else 2.0


func _shove_out() -> void:
	var half := box_size.x * 0.5 + SHOVE_CLEARANCE_METERS
	for body: Node3D in bodies_inside():
		var local := to_local(body.global_position)
		local.x = half if local.x >= 0.0 else -half
		body.global_position = to_global(local)


func _build_wall() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	_body_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(box_size.x, 2.4, box_size.y)
	_body_shape.shape = box
	_body_shape.position.y = 1.2
	_body_shape.disabled = true
	body.add_child(_body_shape)
	add_child(body)

	# Foxy's attacks look for enemy hurt boxes.
	_hurt_box = HurtBox.new()
	_hurt_box.actor = self
	_hurt_box.team = CombatTeams.NONE
	_hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	_hurt_box.collision_mask = 0
	_hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var hurt_box_shape := BoxShape3D.new()
	hurt_box_shape.size = Vector3(box_size.x + 0.6, 1.2, box_size.y)
	hurt_shape.shape = hurt_box_shape
	hurt_shape.position.y = 0.6
	_hurt_box.add_child(hurt_shape)
	add_child(_hurt_box)

	_roots = Node3D.new()
	add_child(_roots)
	var count := maxi(1, roundi(box_size.y / sprite_spacing_meters))
	for index in count:
		var sprite := Sprite3D.new()
		sprite.texture = texture
		sprite.pixel_size = sprite_pixel_size
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.shaded = true
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		if texture != null:
			sprite.offset.y = texture.get_height() * 0.5
		var along := (index + 0.5) / count - 0.5
		sprite.position.z = along * box_size.y
		_roots.add_child(sprite)
	_roots.position.y = -sprite_height()
