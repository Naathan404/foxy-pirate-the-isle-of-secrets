class_name GrapplePost
extends Node3D
## A Tide Grapple anchor. The Charm pulls Foxy to it and reports the hook here, so a lesson
## or a puzzle can react to the first real use without watching the Charm itself.

## Foxy was reeled in by the Charm's hook.
signal hooked
## The hook met this post while `accepts_hook` was off and bounced back.
signal hook_refused

const REFUSING_TINT := Color(0.42, 0.42, 0.5)

## Off while a lesson wants another post: the hook bounces off and the post looks dull.
var accepts_hook := true:
	set(value):
		accepts_hook = value
		($Sprite3D as Sprite3D).modulate = Color.WHITE if value else REFUSING_TINT


## Called by the grapple once the pull toward this post has started.
func notify_hooked() -> void:
	hooked.emit()


func notify_refused() -> void:
	hook_refused.emit()
