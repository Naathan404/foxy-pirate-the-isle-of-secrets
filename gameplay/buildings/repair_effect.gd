class_name RepairEffect
extends Node3D
## Hammer beats throw chips before the rebuilt silhouette settles into place.

const BEAT_SECONDS := 0.16
const SETTLE_SECONDS := 0.32
const HAMMER_BEATS := 3
const IMPACT_SCALE := Vector3(1.07, 0.93, 1.0)
const REVEAL_SCALE := Vector3(0.94, 1.08, 1.0)

@onready var _chips: CPUParticles3D = $Chips
@onready var _sparks: CPUParticles3D = $Sparks


func play(art: Sprite3D, reveal: Callable) -> void:
	var original := art.scale
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	for beat in HAMMER_BEATS:
		tween.tween_callback(_chips.restart)
		tween.tween_property(art, "scale", original * IMPACT_SCALE, BEAT_SECONDS * 0.4)
		tween.tween_property(art, "scale", original, BEAT_SECONDS * 0.6)
	tween.tween_callback(reveal)
	tween.tween_callback(_sparks.restart)
	tween.tween_property(art, "scale", original * REVEAL_SCALE, BEAT_SECONDS)
	tween.tween_property(art, "scale", original, SETTLE_SECONDS).set_trans(Tween.TRANS_BACK)
	await tween.finished
