class_name BlubberbeardThunderRings
extends Node
## Phase 3 attack: nested bands of lightning around the boss, striking from the inside out.
## All bands are outlined at once; each one starts filling as the band inside it strikes, so the
## dodge is to step back into ground that has just been hit. Ticked by the boss, so it freezes
## with hitstop and stops with the attack.

signal ring_struck(index: int, center: Vector3, outer_radius_meters: float)

const THUNDER_SOUND := preload("res://assets/audio/world/thunder_crack.wav")
const DAMAGE_TAG := &"boss_thunder_ring"
const KNOCKBACK_MULTIPLIER := 0.6
## Time the boss stays rooted after the last band lands.
const FINISH_SECONDS := 0.45
const SHAKE_PIXELS := 10.0
const SHAKE_SECONDS := 0.28
const SOUND_VOLUME_DB := -3.0

var _boss: BossBase
var _rings: Array[BlubberbeardThunderRing] = []
var _strike_times: Array[float] = []
var _warning_seconds: Array[float] = []
var _damage_hp := 0.0
var _elapsed := 0.0
var _next_ring := 0
var _running := false


func setup(owner_boss: BossBase) -> void:
	_boss = owner_boss


func is_running() -> bool:
	return _running


func begin(center: Vector3, skill: BlubberbeardSkillData) -> void:
	cancel()
	if skill == null or not is_instance_valid(_boss) or not is_instance_valid(_boss.get_parent()):
		return
	_damage_hp = skill.damage
	_elapsed = 0.0
	_next_ring = 0
	var strike_at := 0.0
	var inner := 0.0
	var outer := skill.thunder_first_radius
	for index: int in skill.thunder_ring_count:
		var warning := skill.thunder_first_telegraph if index == 0 else skill.thunder_step_telegraph
		strike_at += warning
		_warning_seconds.append(warning)
		_strike_times.append(strike_at)
		var ring := BlubberbeardThunderRing.new()
		ring.inner_radius_meters = inner
		ring.outer_radius_meters = outer
		_boss.get_parent().add_child(ring)
		ring.global_position = center
		_rings.append(ring)
		inner = outer
		outer += skill.thunder_ring_width
	_running = true


## Returns true once every band has struck and the boss may recover.
func tick(delta: float) -> bool:
	if not _running:
		return true
	_elapsed += maxf(0.0, delta)
	if _next_ring < _rings.size():
		var ring := _rings[_next_ring]
		var left := _strike_times[_next_ring] - _elapsed
		if is_instance_valid(ring):
			ring.show_warning(1.0 - left / _warning_seconds[_next_ring])
		if left <= 0.0:
			_strike(_next_ring)
			_next_ring += 1
		return false
	if _elapsed < _strike_times.back() + FINISH_SECONDS:
		return false
	_clear_state()
	return true


## Withdraws the bands that have not struck; struck ones finish fading.
func cancel() -> void:
	for index: int in range(_next_ring, _rings.size()):
		if is_instance_valid(_rings[index]):
			_rings[index].queue_free()
	_clear_state()


func _clear_state() -> void:
	_rings.clear()
	_strike_times.clear()
	_warning_seconds.clear()
	_next_ring = 0
	_running = false


func _strike(index: int) -> void:
	var ring := _rings[index]
	if not is_instance_valid(ring):
		return
	ring.strike()
	_damage_target(ring)
	CharmFeel.shake(ring, SHAKE_PIXELS, SHAKE_SECONDS)
	CharmFeel.sound(
		ring, THUNDER_SOUND, ring.global_position, SOUND_VOLUME_DB, 0.9 + 0.1 * float(index)
	)
	ring_struck.emit(index, ring.global_position, ring.outer_radius_meters)


func _damage_target(ring: BlubberbeardThunderRing) -> void:
	var victim := _boss.target
	if not is_instance_valid(victim) or not victim.has_method("receive_damage"):
		return
	if not ring.contains(victim.global_position):
		return
	var damage := DamageContext.new()
	damage.source = _boss
	damage.source_team = CombatTeams.ENEMY
	damage.base_amount_hp = _damage_hp
	damage.amount_hp = _damage_hp
	damage.tag = DAMAGE_TAG
	damage.origin = ring.global_position
	damage.knockback_multiplier = KNOCKBACK_MULTIPLIER
	var applied := float(victim.call("receive_damage", damage))
	if applied > 0.0 and victim is Player and _boss is BlubberbeardBoss:
		(_boss as BlubberbeardBoss).feedback.aoe_hit(victim)
