extends DelayedBlastCharm

const WORD := "SHADOW"


func on_dash_started() -> void:
	if runtime.cooldown_remaining > 0.0:
		return
	runtime.start_cooldown()
	_plant(actor.global_position, CharmBlastVfx.Kind.SHADOW, CharmVfx.SHADOW, WORD)
