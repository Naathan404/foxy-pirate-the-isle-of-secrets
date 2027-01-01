extends EnemyState
## Its strike hit nothing: the lantern is out, it sways on the spot and every hit hurts more.
## When the flame comes back it melts away again.


func _enter() -> void:
	var skeleton := enemy as MistySkeleton
	skeleton.stand()
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.DARK)
	skeleton.get_art().set_slumped(true)


func _exit() -> void:
	var skeleton := enemy as MistySkeleton
	skeleton.get_art().set_slumped(false)
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.LIT)


func _update(_delta: float) -> void:
	var skeleton := enemy as MistySkeleton
	skeleton._set_horizontal_velocity(Vector3.ZERO)
	if not skeleton.is_exposed():
		request_state(skeleton.pick_next_state())
