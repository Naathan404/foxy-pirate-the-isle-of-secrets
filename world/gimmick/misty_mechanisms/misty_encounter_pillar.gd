extends MistyGimmickProp
## Uses the Sync Pillar artwork for a repeatable Misty Swamp encounter.

const NORMAL_ENEMY_SCENES: Array[PackedScene] = [
	preload("res://gameplay/enemies/mushroom/mushroom.tscn"),
	preload("res://gameplay/enemies/venom_vine/venom_vine.tscn"),
	preload("res://gameplay/enemies/firefly/firefly.tscn"),
]
const ELITE_ENEMY_SCENES: Array[PackedScene] = [
	preload("res://gameplay/enemies/mushroom/elite_mushroom.tscn"),
	preload("res://gameplay/enemies/venom_vine/elite_venom_vine.tscn"),
]
const ELITE_CHANCE := 0.10
const SPAWN_OFFSETS_METERS := [
	Vector3(0, 0, -5),
	Vector3(-5, 0, 3),
	Vector3(5, 0, 3),
	Vector3(0, 0, 6),
]

var _enemies_remaining := 0


func _ready() -> void:
	super()
	_refresh_status()


func receive_damage(damage: DamageContext) -> float:
	if _enemies_remaining > 0 or not _is_player_hit(damage):
		return 0.0

	# Reserve the wave immediately since hits can arrive during a physics query.
	_enemies_remaining = SPAWN_OFFSETS_METERS.size()
	_refresh_status()
	_spawn_wave.call_deferred()
	return _confirm_gimmick_hit(damage)


func _spawn_wave() -> void:
	for offset: Vector3 in SPAWN_OFFSETS_METERS:
		var pool := ELITE_ENEMY_SCENES if randf() < ELITE_CHANCE else NORMAL_ENEMY_SCENES
		var scene: PackedScene = pool.pick_random()
		var enemy := scene.instantiate() as EnemyBase
		enemy.position = offset
		enemy.destroy_on_death = true
		enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
		add_child(enemy)


func _on_enemy_died() -> void:
	_enemies_remaining -= 1
	_refresh_status()


func _refresh_status() -> void:
	_set_art_active(_enemies_remaining > 0)
	if _enemies_remaining > 0:
		_cue.dial(_enemies_remaining / float(SPAWN_OFFSETS_METERS.size()))
		_cue.say("%d enemies left", GimmickCue.Press.NONE, [_enemies_remaining])
	else:
		_cue.invite_strike("MISTY_CUE_RAID")
