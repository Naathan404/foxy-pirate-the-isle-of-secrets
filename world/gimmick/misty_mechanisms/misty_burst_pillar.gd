class_name MistyBurstPillar
extends MistyGimmickProp
## Lights when Foxy deals `required_damage` within `window_seconds` of the first blow. With
## `receives_enemy_attacks` on, a Firefly blowing up beside it fills it at once (room 30).

signal charged

const COMPLETION_COLOR := Color(1.0, 0.37, 0.30)
const BLAST_TAG := &"blast"
const BLAST_PROMPT := "MISTY_CUE_CHARGE_OR_BLAST"

@export_range(0.05, 15.0, 0.05, "suffix:s") var window_seconds: float = 1.0
@export_range(0.01, 1000.0, 0.01, "suffix:HP") var required_damage: float = 10.0
## Optional: keeps the pillar full for the rest of the run. For a pillar that works alone;
## one that feeds a Sync Pillar is remembered by that pillar's own flag.
@export var completion_flag: StringName

var _remaining: float = 0.0
var _accumulated_damage: float = 0.0

@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	super()
	if receives_enemy_attacks:
		set_prompt(BLAST_PROMPT)
	if not completion_flag.is_empty() and _session.has_story_flag(completion_flag):
		restore_charge()


func _physics_process(delta: float) -> void:
	if _remaining <= 0.0:
		return
	_remaining = maxf(_remaining - delta, 0.0)
	if _remaining <= 0.0 and not is_charged():
		_accumulated_damage = 0.0
		_cue.reset()


func is_charged() -> bool:
	return _accumulated_damage >= required_damage


## Shows the pillar already full: its sync pillar was finished on an earlier visit.
func restore_charge() -> void:
	_accumulated_damage = required_damage
	_remaining = 0.0
	_show_completion(COMPLETION_COLOR, false)
	_cue.finish()


## Replaces the card, for rooms where filling the pillar is not the whole rule.
func set_prompt(text_key: String) -> void:
	_cue.set_idle_prompt(text_key)


## Drops built power, as if the pillar had never been hit, and says why (MistyGhostOrder).
func reject_charge(reason_key: String) -> void:
	_accumulated_damage = 0.0
	_remaining = 0.0
	_set_art_active(false)
	_cue.reset()
	_cue.announce(reason_key)


func receive_damage(damage: DamageContext) -> float:
	var is_blast := (
		damage != null and damage.source_team == CombatTeams.ENEMY and damage.tag == BLAST_TAG
	)
	if not is_blast and not _is_player_hit(damage):
		return 0.0
	if not is_charged():
		if _remaining <= 0.0:
			_remaining = window_seconds
		_accumulated_damage += required_damage if is_blast else damage.amount_hp
		_cue.dial(_accumulated_damage / required_damage, COMPLETION_COLOR)
		if is_charged():
			_remaining = 0.0
			_show_completion(COMPLETION_COLOR)
			_cue.finish()
			_cue.count_use()
			if not completion_flag.is_empty():
				_session.set_story_flag(completion_flag)
			charged.emit()
	return _confirm_gimmick_hit(damage)
