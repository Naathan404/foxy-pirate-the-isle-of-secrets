extends AudioStreamPlayer
## Typing blips for dialogue drawn outside Dialogic (Captain Pico's own UI). Uses the same
## sounds and volume as the Dialogic textbox, so every NPC types alike.

const SOUNDS: Array[AudioStream] = [
	preload("res://addons/dialogic/Example Assets/sound-effects/typing1.wav"),
	preload("res://addons/dialogic/Example Assets/sound-effects/typing2.wav"),
	preload("res://addons/dialogic/Example Assets/sound-effects/typing3.wav"),
	preload("res://addons/dialogic/Example Assets/sound-effects/typing4.wav"),
	preload("res://addons/dialogic/Example Assets/sound-effects/typing5.wav"),
]
const VOLUME_DB := -10.0
const SILENT_CHARACTERS := " .,!?\n"

## Spoken characters between two blips; Pico types slower than Dialogic restarts its sound.
@export_range(1, 8) var characters_per_blip: int = 2
@export_range(0.5, 2.0, 0.01) var voice_pitch: float = 1.25
@export_range(0.0, 0.5, 0.01) var pitch_variance: float = 0.06

var _revealed := 0
var _spoken_since_blip := 0


func _ready() -> void:
	bus = &"UI"
	volume_db = VOLUME_DB


## Call when a new line starts typing.
func restart() -> void:
	stop()
	_revealed = 0
	_spoken_since_blip = characters_per_blip - 1


## Call while the line types, with the label's text without tags and the visible count.
## Skipping to the end of a line should not call this, so the rest stays silent.
func reveal(text: String, visible_count: int) -> void:
	var target := mini(visible_count, text.length())
	var due := false
	while _revealed < target:
		if not SILENT_CHARACTERS.contains(text[_revealed]):
			_spoken_since_blip += 1
			due = due or _spoken_since_blip >= characters_per_blip
		_revealed += 1
	if not due:
		return
	# A long frame can reveal several characters; one blip covers them all.
	_spoken_since_blip = 0
	stream = SOUNDS.pick_random()
	pitch_scale = voice_pitch + randf_range(-pitch_variance, pitch_variance)
	play()
