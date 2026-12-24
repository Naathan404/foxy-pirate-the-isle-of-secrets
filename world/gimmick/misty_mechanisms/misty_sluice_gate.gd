class_name MistySluiceGate
extends Node3D
## A sluice gate between two field plots (Misty room 15). A hit from Foxy lifts it: if one of
## its plots is flooded, the water runs into the other over `flow_seconds`. If neither plot
## holds the water, the gate only rattles. Both plots are reserved until the transfer finishes.

signal flowed

const BODY_RADIUS_METERS := 0.6
const BODY_HEIGHT_METERS := 2.4
const RATTLE_METERS := 0.06

@export var plot_a: MistyFloodPlot
@export var plot_b: MistyFloodPlot
@export_range(0.2, 5.0, 0.1, "suffix:s") var flow_seconds: float = 1.5
## Shown while the water runs through. Same frame as the closed art on `Visual`.
@export var open_texture: Texture2D
@export var flow_sound: AudioStream

var _visual: Sprite3D
var _closed_texture: Texture2D
var _flowing := false
var _status_key: StringName
@onready var _status := $Status as Label3D


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Sprite3D
	if _visual != null:
		_closed_texture = _visual.texture
	_build()
	_update_status()


func _process(_delta: float) -> void:
	_update_status()


func _plots_busy() -> bool:
	return plot_a.water_in_motion or plot_b.water_in_motion


func _update_status() -> void:
	if plot_a == null or plot_b == null:
		return
	var key := &"MISTY_15_GATE_DRY"
	if _plots_busy():
		key = &"MISTY_15_GATE_FLOWING"
	elif plot_a.flooded or plot_b.flooded:
		key = &"MISTY_15_GATE_READY"
	if key == _status_key:
		return
	_status_key = key
	_status.text = key


func is_flowing() -> bool:
	return _flowing


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	if plot_a == null or plot_b == null or _plots_busy():
		return 0.0
	var from: MistyFloodPlot = null
	var to: MistyFloodPlot = null
	if plot_a != null and plot_a.flooded:
		from = plot_a
		to = plot_b
	elif plot_b != null and plot_b.flooded:
		from = plot_b
		to = plot_a
	if from == null or to == null:
		_rattle()
		return 0.0
	_flow(from, to)
	return 0.0


func _flow(from: MistyFloodPlot, to: MistyFloodPlot) -> void:
	_flowing = true
	from.water_in_motion = true
	to.water_in_motion = true
	if _visual != null and open_texture != null:
		_visual.texture = open_texture
	if flow_sound != null:
		get_node("/root/AudioManager").call("play_sfx_3d", flow_sound, global_position)
	# The new plot fills first, then the old one drains: a moment with both wet.
	to.set_flooded(true)
	await get_tree().create_timer(flow_seconds).timeout
	from.set_flooded(false)
	if _visual != null:
		_visual.texture = _closed_texture
	from.water_in_motion = false
	to.water_in_motion = false
	_flowing = false
	flowed.emit()


func _rattle() -> void:
	if _visual == null:
		return
	var shake := create_tween()
	shake.tween_property(_visual, "position:x", RATTLE_METERS, 0.05)
	shake.tween_property(_visual, "position:x", -RATTLE_METERS, 0.1)
	shake.tween_property(_visual, "position:x", 0.0, 0.05)


func _build() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = BODY_RADIUS_METERS
	cylinder.height = BODY_HEIGHT_METERS
	shape.shape = cylinder
	shape.position.y = BODY_HEIGHT_METERS * 0.5
	body.add_child(shape)
	add_child(body)
	# Melee and arrows look for enemy hurt boxes.
	var hurt_box := HurtBox.new()
	hurt_box.actor = self
	hurt_box.team = CombatTeams.NONE
	hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, BODY_HEIGHT_METERS, 1.6)
	hurt_shape.shape = box
	hurt_shape.position.y = BODY_HEIGHT_METERS * 0.5
	hurt_box.add_child(hurt_shape)
	add_child(hurt_box)
