class_name MistySustainPillar
extends MistyGimmickProp

signal lit_changed(lit: bool)

const COMPLETION_COLOR := Color(0.80, 0.52, 1.0)

@export_range(0.05, 60.0, 0.05, "suffix:s") var light_seconds: float = 1.5
@export var required_weapon: WeaponData
@export var keep_lit_after_hit := false

var _remaining: float = 0.0
var _activation_confirmed: bool = false
## Blood from an open vent (MistyBloodVent, room 18) or flood water (MistyFloodPlot, room 15)
## covers the base: hits do not light it.
var _doused: bool = false
## Status shown while doused: says what covers it and how to clear it. Translation key.
var _doused_status: String = ""
## While above 0 a lit pillar does not burn down (MistyAnchorBell, room 41).
var _hold_remaining: float = 0.0

@onready var _status: Label3D = $Status


func _ready() -> void:
	super()
	_show_inactive_status()


func _physics_process(delta: float) -> void:
	if _hold_remaining > 0.0:
		_hold_remaining = maxf(_hold_remaining - delta, 0.0)
		return
	if _remaining <= 0.0:
		return
	_remaining = maxf(_remaining - delta, 0.0)
	if not is_lit():
		_set_art_active(false)
		_show_inactive_status()
		lit_changed.emit(false)
	else:
		_status.text = "%.1fs" % _remaining


func is_lit() -> bool:
	return _activation_confirmed or _remaining > 0.0


## Freezes the light timer for `seconds`: pillars lit before or during the hold stay lit
## until it ends, then burn down as usual.
func hold(seconds: float) -> void:
	_hold_remaining = maxf(_hold_remaining, seconds)


## A doused pillar ignores hits and goes dark; clearing it lets hits light it again. With
## `put_out` false a light already burning is left to burn down; only new hits are ignored.
## `status` (a translation key) tells the player what covers it and how to clear it.
func set_doused(doused: bool, put_out: bool = true, status: String = "") -> void:
	_doused = doused
	_doused_status = status
	if doused and put_out and _remaining > 0.0:
		_remaining = 0.0
		_set_art_active(false)
		lit_changed.emit(false)
	if not is_lit():
		_show_inactive_status()


## Once a sync pillar accepts the overlap, this pillar stays lit.
func confirm_activation(flash: bool = true) -> void:
	if _activation_confirmed:
		return
	_activation_confirmed = true
	_remaining = 0.0
	_status.text = tr("Activated")
	_show_completion(COMPLETION_COLOR, flash)


func receive_damage(damage: DamageContext) -> float:
	if damage == null or not is_finite(damage.amount_hp) or damage.amount_hp <= 0.0:
		return 0.0
	if damage.source_team != CombatTeams.PLAYER and damage.source_team != CombatTeams.ENEMY:
		return 0.0
	if required_weapon != null and (
		damage.source_team != CombatTeams.PLAYER or damage.weapon_id != required_weapon.weapon_id
	):
		return 0.0
	if _activation_confirmed:
		return damage.amount_hp
	if _doused:
		return 0.0
	var was_lit := is_lit()
	if keep_lit_after_hit and damage.source_team == CombatTeams.PLAYER:
		confirm_activation()
		lit_changed.emit(true)
		return _confirm_gimmick_hit(damage)
	_remaining = light_seconds
	if not was_lit:
		_set_art_active(true)
		lit_changed.emit(true)
	if damage.source_team == CombatTeams.ENEMY:
		# Repeated poison ticks should keep the crystal lit without restarting its flash.
		return damage.amount_hp
	return _confirm_gimmick_hit(damage)


func _show_inactive_status() -> void:
	if _doused:
		_status.text = tr(_doused_status)
		return
	_status.text = (
		tr("Hit to light it")
		if required_weapon == null
		else tr("Shoot it with the %s") % tr(required_weapon.display_name)
	)
