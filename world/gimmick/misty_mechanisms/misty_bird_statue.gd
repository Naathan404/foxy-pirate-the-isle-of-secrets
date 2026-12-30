class_name MistyBirdStatue
extends Node3D
## A stone bird by a park fountain (Misty rooms 16 and 37). It glows wet while the fountain points
## at it, and reports Foxy's hits to its MistyBirdChorus.

signal struck

const BODY_RADIUS_METERS := 0.5
const BODY_HEIGHT_METERS := 2.0
const BIRD_PROMPT := "MISTY_CUE_BIRD"
const FLOWER_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_bird_flower.png"
)
const FLOWER_WIDTH_METERS := 0.85
const FLOWER_RING_METERS := 1.5
## Flowers stand this far apart along the arc in front of the bird, where nothing hides them.
const FLOWER_STEP_DEGREES := 34.0
const WILTED_COLOR := Color(0.42, 0.3, 0.2)

## The bird glistening under the fountain's jet. Same frame as the dry art on `Visual`.
@export var lit_texture: Texture2D
## Flowers growing at its feet: its place in the order of a dry fountain (room 37). 0 = none.
@export_range(0, 6) var flower_count: int = 0
## Its flowers have withered: dark, but still there to count.
@export var wilted: bool = false

var _visual: Sprite3D
var _dry_texture: Texture2D

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Sprite3D
	if _visual != null:
		_dry_texture = _visual.texture
	_build()
	_grow_flowers()


func set_lit(lit: bool) -> void:
	if _visual != null and lit_texture != null:
		_visual.texture = lit_texture if lit else _dry_texture


## Shows the strike ring while the fountain waits for an answer.
func set_listening(listening: bool) -> void:
	if listening:
		_cue.invite_strike(BIRD_PROMPT)
	else:
		_cue.finish()


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	if _cue.ring == GimmickCue.Ring.STRIKE:
		_cue.count_use()
	struck.emit()
	return 0.0


func _grow_flowers() -> void:
	for index in flower_count:
		var flower := Sprite3D.new()
		flower.texture = FLOWER_TEXTURE
		flower.pixel_size = FLOWER_WIDTH_METERS / FLOWER_TEXTURE.get_width()
		flower.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		flower.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		flower.offset.y = FLOWER_TEXTURE.get_height() * 0.5
		if wilted:
			flower.modulate = WILTED_COLOR
		var turn := deg_to_rad((index - (flower_count - 1) * 0.5) * FLOWER_STEP_DEGREES)
		flower.position = Vector3.BACK.rotated(Vector3.UP, turn) * FLOWER_RING_METERS
		add_child(flower)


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
	GimmickHurtBox.attach(
		self, Vector3(1.3, BODY_HEIGHT_METERS, 1.3), _visual, DestructibleProp.SoundMaterial.STONE
	)
