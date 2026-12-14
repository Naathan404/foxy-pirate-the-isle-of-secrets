extends RefCounted
## Listen to accepted casts and resolved benefits. A single impact can hit a whole pack.

const CAST_DB := -14.0
const PROC_DB := -17.0
const PROC_INTERVAL_MSEC := 180
const STACK_CHARMS: Array[StringName] = [&"berserker", &"pirates_greed"]
const STAT_CHARMS: Array[StringName] = [&"turtle_shell", &"gale_pace", &"endurance_vessel"]
const TIDE := preload("res://assets/audio/charms/tide.wav")
const SHADOW := preload("res://assets/audio/charms/shadow.wav")
const ICE := preload("res://assets/audio/charms/ice.wav")
const FIRE := preload("res://assets/audio/charms/fire.wav")
const STEEL := preload("res://assets/audio/charms/steel.wav")
const STORM := preload("res://assets/audio/charms/storm.wav")
const ANCHOR := preload("res://assets/audio/charms/anchor.wav")
const FLURRY := preload("res://assets/audio/charms/flurry.wav")
const WARD := preload("res://assets/audio/charms/ward.wav")
const MEND := preload("res://assets/audio/charms/mend.wav")
const GOLD := preload("res://assets/audio/charms/gold.wav")
const BLOOD := preload("res://assets/audio/charms/blood.wav")
const FOCUS := preload("res://assets/audio/charms/focus.wav")
const FURY := preload("res://assets/audio/charms/fury.wav")
const CUES: Dictionary[StringName, AudioStream] = {
	&"abyssal_whirlpool": TIDE,
	&"sea_phantom": TIDE,
	&"shadow_lunge": SHADOW,
	&"shadow_renment": SHADOW,
	&"echo_step": SHADOW,
	&"backstabber": SHADOW,
	&"glacial_spikes": ICE,
	&"meteor_strike": FIRE,
	&"dead_mans_salute": FIRE,
	&"crescent_cleave": STEEL,
	&"skull_cracker": STEEL,
	&"double_strike": STEEL,
	&"kraken_march": STORM,
	&"chaos_collector": STORM,
	&"dead_mans_anchor": ANCHOR,
	&"tide_grapple": ANCHOR,
	&"arrow_rain": FLURRY,
	&"buckshot_salvo": FLURRY,
	&"gale_pace": FLURRY,
	&"turtle_shell": WARD,
	&"lava_shield": WARD,
	&"life_steal": MEND,
	&"fortune_leaf": MEND,
	&"endurance_vessel": MEND,
	&"midas_hand": GOLD,
	&"pirates_greed": GOLD,
	&"devil_contract": BLOOD,
	&"crimson_band": BLOOD,
	&"flawless_prowess": FOCUS,
	&"hawk_eyes": FOCUS,
	&"momentum_strike": FOCUS,
	&"berserker": FURY,
	&"death_bloom": FURY,
}

var _last_proc: Dictionary[StringName, int] = {}
var _stacks: Dictionary[StringName, int] = {}


func listen(runtime: CharmRuntime, actor: Node3D) -> void:
	var id := runtime.definition.charm_id
	if not CUES.has(id) or id in STAT_CHARMS:
		return
	if runtime.definition.is_active():
		runtime.activated.connect(_play.bind(actor, id, CAST_DB))
	elif id in STACK_CHARMS:
		_stacks[id] = runtime.counter
		runtime.counter_changed.connect(_on_stack_changed.bind(actor, id))
	elif id != &"sea_phantom":
		# Sea Phantom already has separate launch and contact sounds in the effect.
		runtime.proc_triggered.connect(_proc.bind(actor, id).unbind(2))
		runtime.gain_ticked.connect(_proc.bind(actor, id).unbind(3))


func _on_stack_changed(count: int, actor: Node3D, id: StringName) -> void:
	if count > _stacks[id]:
		_proc(actor, id)
	_stacks[id] = count


func _proc(actor: Node3D, id: StringName) -> void:
	var now := Time.get_ticks_msec()
	if _last_proc.has(id) and now - _last_proc[id] < PROC_INTERVAL_MSEC:
		return
	_last_proc[id] = now
	_play(actor, id, PROC_DB)


func _play(actor: Node3D, id: StringName, volume_db: float) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	actor.get_node("/root/AudioManager").play_sfx(CUES[id], volume_db)
