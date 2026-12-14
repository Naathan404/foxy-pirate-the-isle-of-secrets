class_name BlubberbeardLastStand
extends RefCounted
## One-time finale: low on health, the captain throws every signature pattern in a row while
## nothing can hurt him, then stands spent and open to the finishing blows.

const HEALTH_RATIO := 0.1
const ORDER: Array[int] = [
	BlubberbeardSkillData.Kind.TIDAL_QUAKE,
	BlubberbeardSkillData.Kind.POWDER_SHOW,
	BlubberbeardSkillData.Kind.THUNDER_SPIRAL,
]
const INTRO_SECONDS := 1.6
const GAP_SECONDS := 0.45
const EXHAUSTED_SECONDS := 4.0

var pending := false
var running := false

var _used := false
var _queue: Array[int] = []


func notice_health(ratio: float) -> void:
	if not _used and ratio > 0.0 and ratio <= HEALTH_RATIO:
		_used = true
		pending = true


func start() -> void:
	pending = false
	running = true
	_queue = ORDER.duplicate()


func has_next() -> bool:
	return running and not _queue.is_empty()


## The next pattern's data, borrowed from the latest phase that defines it.
func take_next(data: BossData) -> BlubberbeardSkillData:
	while not _queue.is_empty():
		var kind: int = _queue.pop_front()
		for index: int in range(data.phases.size() - 1, -1, -1):
			for candidate: BossSkillData in data.phases[index].skills:
				var skill := candidate as BlubberbeardSkillData
				if skill != null and skill.kind == kind:
					return skill
	return null


func finish() -> void:
	running = false
	_queue.clear()
