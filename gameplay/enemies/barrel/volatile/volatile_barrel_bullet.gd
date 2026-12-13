class_name VolatileBarrelBullet
extends BarrelBullet
## Red powder shot. `lob` turns it into a bomb that arcs onto a marked spot; the warning strike
## waiting there is the blast, so this node only has to arrive with it.

const RED_IMPACT_SCENE := preload(
	"res://gameplay/enemies/barrel/volatile/volatile_bullet_impact.tscn"
)
const BLINK_HZ := 8.0
const BLINK_COLOR := Color(1.0, 0.95, 0.45)
## Ending this much before the planned landing means something stopped the bomb on the way.
const EARLY_HIT_MARGIN_SECONDS := 0.2

var _warning: StormStrike
var _flight_seconds: float = 0.0


func _process(delta: float) -> void:
	super(delta)
	if _flight_seconds <= 0.0:
		return
	var lit := fmod(_age_seconds * BLINK_HZ, 1.0) < 0.5
	sprite.modulate = BLINK_COLOR if lit else Color.WHITE


## Aims the arc so the shot reaches `landing` after `flight_seconds`.
func lob(landing: Vector3, flight_seconds: float, warning: StormStrike) -> void:
	_flight_seconds = flight_seconds
	_warning = warning
	var offset := landing - global_position
	_velocity = offset / flight_seconds
	_velocity.y += 0.5 * gravity * flight_seconds
	_direction = Vector3(offset.x, 0.0, offset.z).normalized()


## Withdraws the blast if it has not gone off.
func defuse() -> void:
	if is_instance_valid(_warning):
		_warning.cancel()
	_warning = null


func finish() -> void:
	if _age_seconds < _flight_seconds - EARLY_HIT_MARGIN_SECONDS:
		defuse()
	super()


func _create_impact() -> BarrelInkSplash:
	return RED_IMPACT_SCENE.instantiate() as BarrelInkSplash


## A bomb ends where it first lands instead of bouncing on.
func _spawn_impact(at: Vector3, normal: Vector3 = Vector3.ZERO) -> void:
	super(at, normal)
	if _flight_seconds > 0.0 and normal != Vector3.ZERO:
		finish.call_deferred()
