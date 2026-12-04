class_name ShotgunFx
extends Node3D
## Short-lived shotgun presentation: muzzle fire, smoke, sparks, blast waves and spent shells.
## Each burst is one node that animates its own quads and frees itself; gameplay never
## waits on it, so hitstop and scene changes cannot leave it stuck.

enum Shape {
	GLOW,
	STAR,
	STREAK,
	FLAME,
	SMOKE,
	RING,
	EMBER,
	CONE_WAVE,
	SCORCH,
	TELEGRAPH,
	BALL,
	CRACKS,
	BLAST,
}
enum Orient { BILLBOARD, AXIS, FLAT }

const FX_SHADER: Shader = preload("res://gameplay/weapons/shotgun_fx.gdshader")
const SHELL_TEXTURE: Texture2D = preload("res://assets/ui/player_hud/shotgun/shell_loaded.png")
const SHOUT_FONT: Font = preload("res://assets/fonts/PatrickHand-Regular.ttf")
const FIRE := Color(1.0, 0.52, 0.14)
const HOT_CORE := Color(1.0, 0.95, 0.78)
const POWDER_GOLD := Color(1.0, 0.78, 0.3)
const SMOKE := Color(0.86, 0.8, 0.74, 0.9)
const SOOT := Color(0.36, 0.3, 0.28, 0.85)
## What the gunpowder fireballs cool into: dark enough to contrast with pale sand.
const POWDER_SMOKE := Color(0.42, 0.3, 0.27, 0.7)
## Saturated orange for ground shock fronts, which wash out on sand when pale.
const FIRE_DEEP := Color(1.0, 0.3, 0.03)
const SCORCH := Color(0.14, 0.07, 0.04, 0.6)
const SAND := Color(0.62, 0.45, 0.26, 1.0)
## How much fire covers what is behind it, so it still reads on bright sand (0 = pure glow).
const FIRE_COVER := 0.45
const GROUND_LIFT_UNITS := 0.12
const GRAVITY_UNITS := 9.8
const SHELL_HEIGHT_UNITS := 0.16
const SHELL_BOUNCE_DAMPING := 0.42
const SHELL_LIFETIME_SECONDS := 1.6
const LIGHT_ENERGY := 6.0
## Distances of the broadside's explosion rows, as fractions of its range.
const CHAIN_ROWS: Array[float] = [0.34, 0.63, 0.93]
const CHAIN_START_SECONDS := 0.05
const CHAIN_STEP_SECONDS := 0.085
const SECOND_WAVE_SECONDS := 0.13
const BURN_HEIGHT_UNITS := 0.7
const FOLLOW_INTERVAL_SECONDS := 0.045

var _sprites: Array[Dictionary] = []
var _shells: Array[Dictionary] = []
var _pending: Array[Dictionary] = []
var _followers: Array[Dictionary] = []
var _light: OmniLight3D
var _light_seconds := 0.0
var _light_age := 0.0
var _light_energy := 0.0
var _floor_y := 0.0


## Muzzle fire, smoke and an ejected shell for one normal shot.
static func muzzle_blast(
	parent: Node, muzzle: Vector3, direction: Vector3, floor_y: float, strength: float = 1.0
) -> ShotgunFx:
	var fx := _create(parent, muzzle, floor_y)
	if fx == null:
		return null
	var forward := _flat(direction)
	var size := strength
	var front := muzzle + forward * 0.15
	fx.set_cover(
		fx.add_quad(Shape.STAR, Orient.BILLBOARD, front, 0.13, 1.3 * size, 2.3 * size), FIRE_COVER
	)
	fx.add_quad(
		Shape.STAR, Orient.BILLBOARD, front, 0.08, 0.6 * size, 1.1 * size, Vector3.ZERO, HOT_CORE
	)
	var flame := fx.add_quad(
		Shape.FLAME,
		Orient.AXIS,
		muzzle + forward * 0.95 * size,
		0.16,
		Vector2(2.1, 1.0) * size,
		Vector2(2.8, 1.45) * size,
		forward
	)
	fx.set_cover(flame, 0.65)
	fx.add_quad(
		Shape.GLOW, Orient.BILLBOARD, muzzle, 0.2, 1.7 * size, 2.6 * size, Vector3.ZERO, FIRE
	)
	fx.add_ring(muzzle + forward * 0.35, 0.2, 0.8 * size, 2.1 * size, 0.35)
	fx.add_blast(muzzle + forward * 0.45 * size, 1.15 * size, 0.2)
	for index in 14:
		var spread := (forward + _random_side(forward) * randf_range(-0.6, 0.6)).normalized()
		fx.add_spark(muzzle, spread * randf_range(8.0, 17.0) * size, randf_range(0.15, 0.28))
	for index in 6:
		var rise := forward * randf_range(1.0, 3.0) + Vector3.UP * randf_range(0.8, 2.2)
		fx.add_ember(muzzle, rise, randf_range(0.35, 0.7))
	for index in 4:
		var drift := forward * randf_range(0.9, 2.2) + Vector3.UP * randf_range(0.3, 0.8)
		fx.add_fireball(
			muzzle + forward * randf_range(0.35, 0.85), drift, randf_range(0.55, 0.85) * size
		)
	fx.add_smoke(
		Vector3(muzzle.x, floor_y + 0.25, muzzle.z) - forward * 0.8,
		-forward * 1.2 + Vector3.UP * 0.3,
		0.55 * size
	)
	fx.flash_light(muzzle, FIRE, LIGHT_ENERGY * 1.5 * size, 0.12)
	fx.eject_shell(muzzle - forward * 0.45, forward)
	return fx


## The skill's full-power broadside: muzzle nova, shock fronts sweeping the cone, a rolling
## chain of ground explosions, fire pillars, cracked earth, smoke wall and flying grit.
static func broadside_blast(
	parent: Node,
	muzzle: Vector3,
	direction: Vector3,
	floor_y: float,
	range_units: float,
	cone_half_angle: float
) -> ShotgunFx:
	var fx := _create(parent, muzzle, floor_y)
	if fx == null:
		return null
	var forward := _flat(direction)
	var ground := Vector3(muzzle.x, floor_y + GROUND_LIFT_UNITS, muzzle.z)
	fx._add_muzzle_nova(muzzle, forward)
	fx._add_ground_shock(ground, forward, range_units, cone_half_angle)
	fx._add_blast_debris(muzzle, forward, range_units, cone_half_angle)
	fx._add_explosion_chain(ground, forward, range_units, cone_half_angle)
	fx.flash_light(muzzle + forward * 1.4, FIRE, LIGHT_ENERGY * 4.0, 0.55)
	fx.eject_shell(muzzle - forward * 0.45, forward)
	fx.eject_shell(muzzle - forward * 0.4, forward)
	return fx


## A ball bursting: pop, ground ring, fire, sparks and grit. `size` 1 is a medium burst.
static func explosion(parent: Node, at: Vector3, floor_y: float, size: float) -> void:
	var fx := _create(parent, at, floor_y)
	if fx != null:
		fx.add_burst(at, size)


## Pellet impact: a hot pop, a shock ring and sparks thrown along the shot.
static func impact(parent: Node, at: Vector3, direction: Vector3, strength: float = 1.0) -> void:
	var fx := _create(parent, at, at.y - 1.0)
	if fx == null:
		return
	var forward := _flat(direction)
	fx.set_cover(
		fx.add_quad(Shape.STAR, Orient.BILLBOARD, at, 0.12, 0.7 * strength, 1.35 * strength),
		FIRE_COVER
	)
	fx.add_quad(Shape.GLOW, Orient.BILLBOARD, at, 0.16, 0.7 * strength, 1.4 * strength)
	fx.add_ring(at, 0.22, 0.4 * strength, 1.5 * strength, 0.4)
	fx.add_blast(at, 1.05 * strength, 0.28)
	fx.add_fireball(at, forward * 1.1 + Vector3.UP * 0.6, 0.42 * strength)
	for index in 8:
		var bounce := forward + _random_side(forward) * randf_range(-1.1, 1.1) + Vector3.UP * 0.5
		fx.add_spark(
			at, bounce.normalized() * randf_range(4.0, 10.0) * strength, randf_range(0.12, 0.26)
		)


## Ball stopped by a wall: a pop, a dusty puff and ricochet sparks.
static func wall_puff(parent: Node, at: Vector3, normal: Vector3) -> void:
	var fx := _create(parent, at, at.y - 1.0)
	if fx == null:
		return
	var away := normal if not normal.is_zero_approx() else Vector3.UP
	fx.add_quad(Shape.STAR, Orient.BILLBOARD, at + away * 0.1, 0.1, 0.45, 0.9)
	fx.add_smoke(
		at + away * 0.05, away * 0.8 + Vector3.UP * 0.35, 0.45, Color(0.62, 0.55, 0.45, 0.8)
	)
	for index in 5:
		var bounce := (away + _random_side(away) * randf_range(-1.2, 1.2)).normalized()
		fx.add_spark(at, bounce * randf_range(4.0, 7.0), randf_range(0.1, 0.2))


## Keeps flames licking off `target` while it is thrown back; `dusty` kicks up sand instead.
static func trail_behind(parent: Node, target: Node3D, seconds: float, dusty: bool) -> void:
	if not is_instance_valid(target):
		return
	var fx := _create(parent, target.global_position, target.global_position.y)
	if fx == null:
		return
	var follower := {
		&"target": weakref(target), &"age": 0.0, &"life": seconds, &"timer": 0.0, &"dusty": dusty
	}
	if not dusty:
		var start := target.global_position + Vector3.UP * BURN_HEIGHT_UNITS
		follower[&"trail"] = ShotgunPelletVisual.make_trail(parent, start, 0.8, 0.22)
	fx._followers.append(follower)


## Comic shout that punches in over the blast and drifts up, timed in real seconds.
static func shout(parent: Node, at: Vector3, text: String) -> void:
	if text.is_empty() or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var label := Label3D.new()
	label.text = text
	label.font = SHOUT_FONT
	label.font_size = 150
	label.outline_size = 44
	label.pixel_size = 0.01
	label.modulate = Color(1.0, 0.82, 0.25)
	label.outline_modulate = Color(0.28, 0.05, 0.04)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 20
	label.outline_render_priority = 19
	parent.add_child(label)
	label.global_position = at
	label.scale = Vector3.ONE * 0.2
	var tween := label.create_tween().set_ignore_time_scale()
	tween.tween_property(label, "scale", Vector3.ONE * 1.25, 0.1).set_trans(Tween.TRANS_BACK)
	tween.tween_property(label, "scale", Vector3.ONE, 0.09)
	tween.tween_interval(0.28)
	tween.tween_property(label, "position:y", label.position.y + 0.7, 0.35)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.35)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.35)
	tween.tween_callback(label.queue_free)


## A burst with nothing in it yet, for a caller that feeds it quads for `seconds`.
static func create_empty(parent: Node, at: Vector3, floor_y: float, seconds: float) -> ShotgunFx:
	var fx := _create(parent, at, floor_y)
	if fx != null:
		fx.schedule(seconds, func() -> void: pass)
	return fx


static func _create(parent: Node, at: Vector3, floor_y: float) -> ShotgunFx:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var fx := ShotgunFx.new()
	fx.name = "ShotgunFx"
	fx._floor_y = floor_y
	parent.add_child(fx)
	fx.global_position = at
	return fx


static func _flat(direction: Vector3) -> Vector3:
	var flat := Vector3(direction.x, 0.0, direction.z)
	return flat.normalized() if not flat.is_zero_approx() else Vector3.BACK


static func _random_side(forward: Vector3) -> Vector3:
	var side := forward.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = forward.cross(Vector3.RIGHT)
	return side.normalized()


## Runs `action` after `delay` seconds of game time; the burst stays alive until it has.
func schedule(delay: float, action: Callable) -> void:
	_pending.append({&"delay": delay, &"action": action})


## A camera-facing shock ring.
func add_ring(at: Vector3, life: float, from: float, to: float, cover: float) -> void:
	set_cover(
		add_quad(Shape.RING, Orient.BILLBOARD, at, life, from, to, Vector3.ZERO, POWDER_GOLD), cover
	)


## A shock ring lying on the ground.
func add_ground_ring(at: Vector3, life: float, from: float, to: float, cover: float) -> Dictionary:
	var lying := Basis(Vector3.RIGHT, -PI * 0.5)
	var record := add_quad(
		Shape.RING, Orient.FLAT, at, life, from, to, Vector3.ZERO, FIRE_DEEP, lying
	)
	return set_cover(record, cover)


func add_burst(at: Vector3, size: float) -> void:
	var ground := Vector3(at.x, _floor_y + GROUND_LIFT_UNITS, at.z)
	add_blast(at, 1.9 * size, 0.46)
	set_cover(add_quad(Shape.STAR, Orient.BILLBOARD, at, 0.12, 1.1 * size, 2.4 * size), 0.55)
	add_quad(Shape.GLOW, Orient.BILLBOARD, at, 0.22, 1.1 * size, 2.0 * size)
	add_ground_ring(ground, 0.32, 0.8 * size, 2.8 * size, 0.75)
	for index in 2:
		var drift := Vector3(randf_range(-1.0, 1.0), randf_range(0.8, 1.8), randf_range(-1.0, 1.0))
		add_fireball(at + drift * 0.15, drift, randf_range(0.55, 0.8) * size)
	for index in 6:
		var out := Vector3(randf_range(-1.0, 1.0), randf_range(0.1, 1.0), randf_range(-1.0, 1.0))
		add_spark(at, out.normalized() * randf_range(5.0, 11.0), randf_range(0.15, 0.3))
	for index in 2:
		var toss := Vector3(randf_range(-2.0, 2.0), randf_range(2.5, 5.0), randf_range(-2.0, 2.0))
		add_debris(ground, toss)


## Inked cartoon explosion that blooms, cools to soot and tears apart.
func add_blast(at: Vector3, size: float, life_seconds: float) -> Dictionary:
	var record := add_quad(
		Shape.BLAST, Orient.BILLBOARD, at, life_seconds, size * 0.55, size * 1.15
	)
	var material := record[&"material"] as ShaderMaterial
	material.set_shader_parameter("brightness", 1.12)
	# Holes in the shader do the dissolving, so the quad itself stays solid to the end.
	record[&"hold"] = 0.001
	return record


## A column of fire bursting out of the ground: a tall blast over a rising flame.
func add_pillar(ground: Vector3, height: float, width: float, life_seconds: float) -> void:
	var column := add_blast(ground + Vector3.UP * height * 0.42, width, life_seconds)
	column[&"from"] = Vector2(width * 0.8, height * 0.35)
	column[&"to"] = Vector2(width, height)
	(column[&"material"] as ShaderMaterial).set_shader_parameter("rotation", 0.0)
	var flame := add_quad(
		Shape.FLAME,
		Orient.AXIS,
		ground + Vector3.UP * height * 0.6,
		life_seconds * 0.6,
		Vector2(height * 0.5, width * 1.2),
		Vector2(height * 1.2, width * 0.8),
		Vector3.UP
	)
	set_cover(flame, 0.7)


## Dark fissures that open glowing and cool where they lie.
func add_cracks(ground: Vector3, size: float, life_seconds: float) -> void:
	var lying := Basis(Vector3.RIGHT, -PI * 0.5)
	var record := add_quad(
		Shape.CRACKS,
		Orient.FLAT,
		ground,
		life_seconds,
		size * 0.7,
		size,
		Vector3.ZERO,
		SCORCH,
		lying
	)
	var material := record[&"material"] as ShaderMaterial
	material.set_shader_parameter("additive", 0.0)
	material.set_shader_parameter("core_color", FIRE)
	record[&"hold"] = 0.7


## 1. Point-blank nova: layered stars, three flame tongues, a hot glow and double rings.
func _add_muzzle_nova(muzzle: Vector3, forward: Vector3) -> void:
	var front := muzzle + forward * 0.35
	set_cover(add_quad(Shape.STAR, Orient.BILLBOARD, front, 0.32, 3.4, 6.8), 0.6)
	add_quad(Shape.STAR, Orient.BILLBOARD, front, 0.18, 1.8, 3.8, Vector3.ZERO, HOT_CORE)
	var heart := add_quad(
		Shape.GLOW, Orient.BILLBOARD, front, 0.12, 2.2, 3.4, Vector3.ZERO, HOT_CORE
	)
	set_cover(heart, 0.8)
	for tongue: float in [-0.42, 0.0, 0.42]:
		var axis := forward.rotated(Vector3.UP, tongue)
		var reach := 3.0 if is_zero_approx(tongue) else 2.1
		var flame := add_quad(
			Shape.FLAME,
			Orient.AXIS,
			muzzle + axis * reach,
			0.4,
			Vector2(reach * 1.7, reach * 0.75),
			Vector2(reach * 2.3, reach * 1.1),
			axis
		)
		set_cover(flame, 0.75)
	add_quad(Shape.GLOW, Orient.BILLBOARD, muzzle, 0.5, 3.4, 6.5, Vector3.ZERO, FIRE)
	add_ring(muzzle, 0.4, 2.2, 6.5, 0.2)
	add_ring(muzzle, 0.62, 1.2, 8.5, 0.35)
	add_blast(muzzle + forward * 0.9, 3.4, 0.45)
	for side: float in [-1.0, 1.0]:
		var lane := forward.rotated(Vector3.UP, side * 0.45)
		add_blast(muzzle + lane * 1.5, 2.1, 0.4)


## 2. On the ground: two burning fronts sweep the cone over cracked, scorched sand.
func _add_ground_shock(
	ground: Vector3, forward: Vector3, range_units: float, half_angle: float
) -> void:
	var front := add_ground_cone(
		Shape.CONE_WAVE, ground, forward, range_units * 1.12, half_angle, 0.55
	)
	_deepen(front, 0.9)
	schedule(
		SECOND_WAVE_SECONDS,
		_add_echo_wave.bind(ground + Vector3.UP * 0.02, forward, range_units, half_angle)
	)
	add_ground_cone(Shape.SCORCH, ground, forward, range_units * 0.7, half_angle, 3.0)
	add_cracks(ground + Vector3.UP * 0.01, 3.4, 1.4)
	add_ground_ring(ground, 0.45, 1.0, range_units * 1.15, 0.55)
	add_ground_ring(ground, 0.7, 1.0, range_units * 1.6, 0.4)


func _deepen(record: Dictionary, cover: float) -> void:
	record[&"tint"] = FIRE_DEEP
	(record[&"material"] as ShaderMaterial).set_shader_parameter("color", FIRE_DEEP)
	set_cover(record, cover)


func _add_echo_wave(
	ground: Vector3, forward: Vector3, range_units: float, half_angle: float
) -> void:
	var wave := add_ground_cone(
		Shape.CONE_WAVE, ground, forward, range_units * 1.3, half_angle * 1.15, 0.5
	)
	_deepen(wave, 0.75)


## 3. Fire, sparks, embers, grit and the dust thrown behind Foxy's heels.
func _add_blast_debris(
	muzzle: Vector3, forward: Vector3, range_units: float, half_angle: float
) -> void:
	for index in 10:
		var lane := forward.rotated(Vector3.UP, randf_range(-0.85, 0.85) * half_angle)
		var drift := lane * randf_range(2.5, 5.5) + Vector3.UP * randf_range(0.4, 1.1)
		add_fireball(
			muzzle + lane * randf_range(0.4, range_units * 0.5), drift, randf_range(1.0, 1.6)
		)
	for index in 54:
		var spread := forward.rotated(Vector3.UP, randf_range(-1.1, 1.1) * half_angle)
		spread += Vector3.UP * randf_range(0.0, 0.45)
		add_spark(muzzle, spread.normalized() * randf_range(11.0, 28.0), randf_range(0.24, 0.5))
	for index in 30:
		var rise := forward.rotated(Vector3.UP, randf_range(-1.2, 1.2) * half_angle)
		rise += Vector3.UP * randf_range(0.4, 1.3)
		add_ember(muzzle, rise * randf_range(2.0, 7.0), randf_range(0.8, 1.8))
	for index in 22:
		var lane := forward.rotated(Vector3.UP, randf_range(-1.0, 1.0) * half_angle)
		var at := Vector3(muzzle.x, _floor_y + 0.1, muzzle.z)
		at += lane * randf_range(0.5, range_units * 0.8)
		add_debris(at, lane * randf_range(1.5, 4.5) + Vector3.UP * randf_range(3.0, 6.5))
	for index in 8:
		var side := _random_side(forward) * randf_range(-0.9, 0.9)
		add_smoke(
			Vector3(muzzle.x, _floor_y + 0.3, muzzle.z) - forward * 0.7 + side,
			-forward * randf_range(1.2, 2.8) + Vector3.UP * 0.4,
			randf_range(0.8, 1.2),
			SMOKE
		)


## 4. Rows of ground explosions roll outwards, each with a pillar of flame.
func _add_explosion_chain(
	ground: Vector3, forward: Vector3, range_units: float, half_angle: float
) -> void:
	for row in CHAIN_ROWS.size():
		var count := row + 1
		for index in count:
			var across := 0.0
			if count > 1:
				across = lerpf(-0.72, 0.72, float(index) / float(count - 1))
			across += randf_range(-0.1, 0.1)
			var lane := forward.rotated(Vector3.UP, across * half_angle)
			var at := ground + lane * range_units * CHAIN_ROWS[row]
			var delay := CHAIN_START_SECONDS + row * CHAIN_STEP_SECONDS + randf_range(0.0, 0.03)
			schedule(delay, _erupt.bind(at, 1.2 - row * 0.1))


func _erupt(ground: Vector3, size: float) -> void:
	add_burst(ground + Vector3.UP * 0.45, size)
	add_pillar(ground, 3.2 * size, 1.5 * size, 0.55)
	add_cracks(ground, 1.8 * size, 0.9)
	for index in 4:
		var rise := Vector3(randf_range(-0.8, 0.8), randf_range(2.5, 5.5), randf_range(-0.8, 0.8))
		add_ember(ground + Vector3.UP * 0.3, rise, randf_range(0.7, 1.3))


## Adds one animated quad. `size` is uniform for billboards and (length, width) for axis
## streaks; `scale_from`/`scale_to` interpolate over `life_seconds` with an ease-out.
func add_quad(
	shape: Shape,
	orient: Orient,
	at: Vector3,
	life_seconds: float,
	scale_from: Variant,
	scale_to: Variant,
	axis: Vector3 = Vector3.ZERO,
	tint: Color = FIRE,
	flat_basis: Basis = Basis.IDENTITY
) -> Dictionary:
	var mesh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	mesh.mesh = quad
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = FX_SHADER
	material.set_shader_parameter("shape", shape)
	material.set_shader_parameter("orient", orient)
	material.set_shader_parameter("color", tint)
	material.set_shader_parameter("core_color", HOT_CORE)
	material.set_shader_parameter("seed", randf() * 10.0)
	material.set_shader_parameter("rotation", randf() * TAU)
	if shape in [Shape.SMOKE, Shape.SCORCH]:
		material.set_shader_parameter("additive", 0.0)
	mesh.material_override = material
	add_child(mesh)
	mesh.global_position = at
	var record := {
		&"node": mesh,
		&"material": material,
		&"age": 0.0,
		&"life": maxf(0.01, life_seconds),
		&"from": _as_size(scale_from),
		&"to": _as_size(scale_to),
		&"axis": axis,
		&"basis": flat_basis,
		&"velocity": Vector3.ZERO,
		&"gravity": 0.0,
		&"drag": 0.0,
		&"fade_in": 0.0,
		&"hold": 0.0,
		&"tint": tint,
		&"tint_to": tint,
	}
	_sprites.append(record)
	_apply_record(record, 0.0)
	return record


## Ground-flat cone whose local +X follows `forward`; used for the blast wave and scorch.
func add_ground_cone(
	shape: Shape, at: Vector3, forward: Vector3, radius: float, half_angle: float, life: float
) -> Dictionary:
	# Quad lies in local XY: X forward, Y across, Z up to face the sky (right-handed).
	var basis := Basis(forward, Vector3.UP.cross(forward).normalized(), Vector3.UP)
	var tint := SCORCH if shape == Shape.SCORCH else FIRE
	var record := add_quad(
		shape, Orient.FLAT, at, life, radius * 2.0, radius * 2.0, Vector3.ZERO, tint, basis
	)
	(record[&"material"] as ShaderMaterial).set_shader_parameter("cone_half_angle", half_angle)
	if shape == Shape.SCORCH:
		record[&"hold"] = 0.55
	return record


func add_spark(at: Vector3, velocity: Vector3, life_seconds: float) -> void:
	var length := clampf(velocity.length() * 0.05, 0.2, 1.0)
	var record := add_quad(
		Shape.STREAK,
		Orient.AXIS,
		at,
		life_seconds,
		Vector2(length, 0.2),
		Vector2(length * 0.4, 0.08),
		velocity,
		FIRE
	)
	set_cover(record, 0.75)
	record[&"velocity"] = velocity
	record[&"gravity"] = GRAVITY_UNITS * 0.6
	record[&"drag"] = 3.5


func add_ember(at: Vector3, velocity: Vector3, life_seconds: float) -> void:
	var size := randf_range(0.06, 0.12)
	var record := add_quad(Shape.EMBER, Orient.BILLBOARD, at, life_seconds, size, size * 0.3)
	record[&"velocity"] = velocity
	record[&"gravity"] = GRAVITY_UNITS * 0.25
	record[&"drag"] = 1.6


func add_smoke(at: Vector3, drift: Vector3, size: float, tint: Color = SMOKE) -> void:
	var life := randf_range(0.6, 1.0) * (0.8 + size * 0.35)
	var record := add_quad(
		Shape.SMOKE, Orient.BILLBOARD, at, life, size * 0.45, size * 1.6, Vector3.ZERO, tint
	)
	record[&"velocity"] = drift
	record[&"drag"] = 2.2
	record[&"fade_in"] = 0.12


## Fire puff that cools from flame to pale smoke while it drifts and grows.
func add_fireball(at: Vector3, drift: Vector3, size: float) -> void:
	var life := randf_range(0.7, 1.1) * (0.8 + size * 0.3)
	var record := add_quad(
		Shape.SMOKE, Orient.BILLBOARD, at, life, size * 0.5, size * 1.7, Vector3.ZERO, FIRE
	)
	var material := record[&"material"] as ShaderMaterial
	material.set_shader_parameter("additive", 0.25)
	material.set_shader_parameter("core_color", HOT_CORE)
	record[&"tint_to"] = POWDER_SMOKE
	record[&"cool"] = true
	record[&"velocity"] = drift
	record[&"drag"] = 2.4


## Opaque grit thrown up by the blast; falls back under gravity.
func add_debris(at: Vector3, velocity: Vector3) -> void:
	var size := randf_range(0.16, 0.28)
	var record := add_quad(
		Shape.EMBER,
		Orient.BILLBOARD,
		at,
		randf_range(0.5, 0.8),
		size,
		size * 0.8,
		Vector3.ZERO,
		SAND
	)
	var material := record[&"material"] as ShaderMaterial
	material.set_shader_parameter("additive", 0.0)
	material.set_shader_parameter("core_color", SAND.darkened(0.3))
	record[&"velocity"] = velocity
	record[&"gravity"] = GRAVITY_UNITS * 1.3
	record[&"drag"] = 0.6


## 0 keeps a quad as pure added light; higher values also cover the background.
func set_cover(record: Dictionary, amount: float) -> Dictionary:
	(record[&"material"] as ShaderMaterial).set_shader_parameter("additive", 1.0 - amount)
	return record


func flash_light(at: Vector3, tint: Color, energy: float, seconds: float) -> void:
	_light = OmniLight3D.new()
	_light.light_color = tint
	_light.omni_range = 4.5
	_light.shadow_enabled = false
	add_child(_light)
	_light.global_position = at
	_light_energy = energy
	_light_seconds = maxf(0.01, seconds)
	_light_age = 0.0
	_light.light_energy = energy


## A spent shell flips out of the breech, bounces on the floor and fades.
func eject_shell(at: Vector3, forward: Vector3) -> void:
	var shell := Sprite3D.new()
	shell.texture = SHELL_TEXTURE
	shell.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shell.shaded = false
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shell.pixel_size = SHELL_HEIGHT_UNITS / float(SHELL_TEXTURE.get_height())
	add_child(shell)
	shell.global_position = at + Vector3.UP * 0.1
	var side := _random_side(forward) * (1.0 if randf() < 0.5 else -1.0)
	(
		_shells
		. append(
			{
				&"node": shell,
				&"velocity":
				side * randf_range(1.6, 2.6) - forward * 0.8 + Vector3.UP * randf_range(3.0, 4.2),
				&"spin": randf_range(14.0, 22.0) * (1.0 if randf() < 0.5 else -1.0),
				&"age": 0.0,
			}
		)
	)


func _process(delta: float) -> void:
	for index in range(_sprites.size() - 1, -1, -1):
		var record := _sprites[index]
		record[&"age"] = float(record[&"age"]) + delta
		if float(record[&"age"]) >= float(record[&"life"]) + float(record[&"hold"]):
			(record[&"node"] as Node).queue_free()
			_sprites.remove_at(index)
			continue
		_apply_record(record, delta)
	for index in range(_shells.size() - 1, -1, -1):
		if not _update_shell(_shells[index], delta):
			_shells.remove_at(index)
	if is_instance_valid(_light):
		_light_age += delta
		var fade := clampf(1.0 - _light_age / _light_seconds, 0.0, 1.0)
		_light.light_energy = _light_energy * fade * fade
		if fade <= 0.0:
			_light.queue_free()
			_light = null
	_run_pending(delta)
	_update_followers(delta)
	var drawing := not _sprites.is_empty() or not _shells.is_empty() or is_instance_valid(_light)
	if not drawing and _pending.is_empty() and _followers.is_empty():
		queue_free()


func _exit_tree() -> void:
	for follower in _followers:
		if follower.has(&"trail"):
			(follower[&"trail"] as ProjectileFireTrail).abandon()
	_followers.clear()
	_pending.clear()


func _run_pending(delta: float) -> void:
	var due: Array[Callable] = []
	for index in range(_pending.size() - 1, -1, -1):
		_pending[index][&"delay"] = float(_pending[index][&"delay"]) - delta
		if float(_pending[index][&"delay"]) <= 0.0:
			due.append(_pending[index][&"action"])
			_pending.remove_at(index)
	for action in due:
		action.call()


func _update_followers(delta: float) -> void:
	for index in range(_followers.size() - 1, -1, -1):
		if not _update_follower(_followers[index], delta):
			_followers.remove_at(index)


## Returns false once the follower has run out or lost its target.
func _update_follower(follower: Dictionary, delta: float) -> bool:
	var target := (follower[&"target"] as WeakRef).get_ref() as Node3D
	var trail := follower.get(&"trail") as ProjectileFireTrail
	if not is_instance_valid(target) or not target.is_inside_tree():
		if trail != null:
			trail.abandon()
		return false
	var dusty := bool(follower[&"dusty"])
	var at := target.global_position + Vector3.UP * (0.15 if dusty else BURN_HEIGHT_UNITS)
	follower[&"age"] = float(follower[&"age"]) + delta
	if float(follower[&"age"]) >= float(follower[&"life"]):
		if trail != null:
			trail.release(at)
		return false
	if trail != null:
		trail.follow(at)
	follower[&"timer"] = float(follower[&"timer"]) - delta
	if float(follower[&"timer"]) > 0.0:
		return true
	follower[&"timer"] = FOLLOW_INTERVAL_SECONDS
	var jitter := Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.2), randf_range(-0.2, 0.2))
	if dusty:
		add_smoke(at + jitter, Vector3.UP * 0.5 + jitter, randf_range(0.4, 0.65))
	else:
		add_ember(at + jitter, Vector3.UP * randf_range(1.0, 2.5) + jitter * 4.0, 0.5)
		add_fireball(at + jitter, Vector3.UP * 0.8, randf_range(0.25, 0.4))
	return true


func _apply_record(record: Dictionary, delta: float) -> void:
	var node := record[&"node"] as MeshInstance3D
	var material := record[&"material"] as ShaderMaterial
	var age := float(record[&"age"])
	var life := float(record[&"life"])
	var hold := float(record[&"hold"])
	var t := clampf(age / life, 0.0, 1.0)
	var velocity: Vector3 = record[&"velocity"]
	if not velocity.is_zero_approx() or float(record[&"gravity"]) > 0.0:
		velocity += Vector3.DOWN * float(record[&"gravity"]) * delta
		velocity *= exp(-float(record[&"drag"]) * delta)
		record[&"velocity"] = velocity
		node.global_position += velocity * delta
	var eased := 1.0 - pow(1.0 - t, 3.0)
	var size: Vector2 = (record[&"from"] as Vector2).lerp(record[&"to"], eased)
	var axis: Vector3 = record[&"axis"]
	if not velocity.is_zero_approx() and not axis.is_zero_approx():
		axis = velocity
	var flat_basis: Basis = record[&"basis"]
	if not axis.is_zero_approx():
		# The shader rebuilds the width axis to face the camera; only its length matters here.
		var forward := axis.normalized()
		var normal := _random_side(forward)
		node.global_basis = Basis(forward * size.x, forward.cross(normal) * size.y, normal)
	elif flat_basis != Basis.IDENTITY:
		node.global_basis = flat_basis * Basis.from_scale(Vector3(size.x, size.y, 1.0))
	else:
		node.global_basis = Basis.from_scale(Vector3(size.x, size.y, 1.0))
	var fade_in := float(record[&"fade_in"])
	var opacity := 1.0 - t * t if hold <= 0.0 else 1.0 - clampf((age - life) / hold, 0.0, 1.0)
	if record.get(&"reverse", false):
		# Played backwards: a ring that gathers inwards and brightens.
		t = 1.0 - t
		opacity = clampf((1.0 - t) * 1.5, 0.0, 1.0)
	if fade_in > 0.0:
		opacity *= clampf(age / fade_in, 0.0, 1.0)
	material.set_shader_parameter("opacity", opacity)
	material.set_shader_parameter("progress", t)
	if record.get(&"cool", false):
		# Flame cools to smoke over the first half of its life, then covers like smoke.
		var cool := clampf(t * 2.2, 0.0, 1.0)
		material.set_shader_parameter(
			"color", (record[&"tint"] as Color).lerp(record[&"tint_to"], cool)
		)
		material.set_shader_parameter("additive", lerpf(0.25, 0.0, cool))


func _update_shell(shell: Dictionary, delta: float) -> bool:
	var node := shell[&"node"] as Sprite3D
	shell[&"age"] = float(shell[&"age"]) + delta
	if float(shell[&"age"]) >= SHELL_LIFETIME_SECONDS:
		node.queue_free()
		return false
	var velocity: Vector3 = shell[&"velocity"]
	velocity += Vector3.DOWN * GRAVITY_UNITS * delta
	var position := node.global_position + velocity * delta
	var rest_height := _floor_y + SHELL_HEIGHT_UNITS * 0.35
	if position.y < rest_height and velocity.y < 0.0:
		position.y = rest_height
		velocity.y = -velocity.y * SHELL_BOUNCE_DAMPING
		velocity.x *= 0.55
		velocity.z *= 0.55
		shell[&"spin"] = float(shell[&"spin"]) * 0.5
	shell[&"velocity"] = velocity
	node.global_position = position
	# Billboards cannot roll, so the tumble is shown by flipping the sprite's width.
	shell[&"angle"] = float(shell.get(&"angle", 0.0)) + float(shell[&"spin"]) * delta
	node.scale.x = cos(float(shell[&"angle"]))
	var remaining := SHELL_LIFETIME_SECONDS - float(shell[&"age"])
	node.modulate.a = clampf(remaining / 0.35, 0.0, 1.0)
	return true


static func _as_size(value: Variant) -> Vector2:
	if value is Vector2:
		return value
	return Vector2(float(value), float(value))
