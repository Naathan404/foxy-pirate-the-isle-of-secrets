class_name GrapplePost
extends Node3D
## A Tide Grapple anchor. The Charm pulls Foxy to it and reports the hook here, so a lesson
## or a puzzle can react to the first real use without watching the Charm itself.

## Foxy was reeled in by the Charm's hook.
signal hooked


## Called by the grapple once the pull toward this post has started.
func notify_hooked() -> void:
	hooked.emit()
