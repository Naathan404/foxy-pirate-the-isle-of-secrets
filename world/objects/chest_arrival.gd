extends Node3D
## The entrance of an earned reward chest: a column of gold light marks the spot, the chest
## plunges out of it, slams down in a burst of sand and sparks and settles with a bounce. It
## stays haloed until opened. Presentation only; while the chest is in the air it cannot be
## hit and does not block movement.
##
## Preload this script and call `play(chest)` right after the chest is placed, and only when
## the player has just earned it: a chest restored on re-entering a room simply stands there.

signal landed

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const RIPPLE_SHADER: Shader = preload("res://gameplay/charms/active/tide_ripple.gdshader")
const THUD_SOUND: AudioStream = preload("res://assets/audio/combat/bow_impact.wav")

const GOLD := Color(1.0, 0.76, 0.24)
const PALE_GOLD := Color(1.0, 0.95, 0.74)
const AMBER := Color(0.62, 0.34, 0.08)
const SAND := Color(0.93, 0.76, 0.46)

## A breath after the last enemy falls (and the gates start to open).
const LEAD_SECONDS := 0.35
const OMEN_SECONDS := 0.85
const FALL_SECONDS := 0.4
const FALL_HEIGHT_METERS := 9.0
const FALL_STRETCH := Vector3(0.8, 1.32, 0.8)
const LAND_SQUASH := Vector3(1.38, 0.62, 1.38)
const SQUASH_SECONDS := 0.07
const REBOUND_SECONDS := 0.55
const HOP_METERS := 0.55
const HOP_SECONDS := 0.16
const HALO_SCALE := 1.45
const HALO_FADE_SECONDS := 0.4
const SHADOW_RADIUS_METERS := 1.25
const OMEN_SHAKE_PIXELS := 2.0
const LAND_SHAKE_PIXELS := 10.0
const LAND_SHAKE_SECONDS := 0.3
const LAND_STOP_SECONDS := 0.06
const LIGHT_ENERGY := 5.0

## Every room that can place a chest offers the entrance to the effect warmup under this key.
const WARMUP_KEY := "chest_arrival"

static var _dot: GradientTexture2D

var _chest: TreasureChest
var _visual: Node3D
var _rest: Vector3
var _rest_scale: Vector3
var _halo: RewardHighlight
var _shadow: MeshInstance3D
var _motes: CPUParticles3D
var _light: OmniLight3D
var _tween: Tween
var _in_the_air := true


## Plays the entrance on a freshly placed chest.
static func play(chest: TreasureChest) -> Node3D:
	var arrival := new()
	chest.add_child(arrival)
	arrival._begin(chest)
	return arrival


## The looks of the entrance that no other effect shares, for the loading screen to draw once.
static func build_warmup_visuals() -> Array[Node]:
	var arrival := new()
	arrival._make_shadow()
	arrival.add_child(arrival._make_particles(1, OMEN_SECONDS, 0.0, 1.0, 1.0))
	return [arrival]


func _begin(chest: TreasureChest) -> void:
	_chest = chest
	_visual = chest.get_node("Visual") as Node3D
	_rest = _visual.position
	_rest_scale = _visual.scale
	_show_chest(false)
	_set_solid(false)
	chest.destroyed.connect(_on_chest_opened, CONNECT_ONE_SHOT)
	_tween = create_tween()
	_tween.tween_interval(LEAD_SECONDS)
	_tween.tween_callback(_show_omen)
	_tween.tween_interval(OMEN_SECONDS)
	_tween.tween_callback(_start_fall)
	_tween.tween_method(_fall, 0.0, 1.0, FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_IN
	)
	_tween.tween_callback(_land)


## Light gathers where the chest will fall.
func _show_omen() -> void:
	_halo = RewardHighlight.attach(self, GOLD)
	_halo.scale = Vector3.ONE * HALO_SCALE
	_halo.burst()
	_shadow = _make_shadow()
	_shadow.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_shadow, "scale", Vector3.ONE, OMEN_SECONDS + FALL_SECONDS)
	_ripple(1.9, OMEN_SECONDS, GOLD, PALE_GOLD, AMBER)
	_motes = _make_particles(36, 0.9, 1.2, 3.2, 0.16)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = 1.6
	_motes.emission_ring_inner_radius = 0.9
	_motes.emission_ring_height = 0.1
	_motes.direction = Vector3.UP
	_motes.spread = 8.0
	_motes.gravity = Vector3(0.0, 2.5, 0.0)
	# Drawn in toward the middle as they rise.
	_motes.radial_accel_min = -3.5
	_motes.radial_accel_max = -2.0
	add_child(_motes)
	_motes.emitting = true
	_light = OmniLight3D.new()
	_light.light_color = GOLD
	_light.omni_range = 7.0
	_light.light_energy = 0.0
	_light.position = Vector3(0.0, 1.6, 0.0)
	add_child(_light)
	create_tween().tween_property(_light, "light_energy", LIGHT_ENERGY * 0.5, OMEN_SECONDS)
	CharmFeel.shake(self, OMEN_SHAKE_PIXELS, OMEN_SECONDS)
	CharmFeel.sound(self, UI_SOUNDS.BLUEPRINT_REVEAL, global_position, -5.0, 1.05)


func _start_fall() -> void:
	_show_chest(true)
	_visual.scale = _rest_scale * FALL_STRETCH
	_fall(0.0)
	CharmFeel.sound(self, CharmFeel.WHOOSH_SOUND, global_position, -4.0, 0.7)


func _fall(progress: float) -> void:
	_visual.position = _rest + Vector3.UP * FALL_HEIGHT_METERS * (1.0 - progress)


func _land() -> void:
	_in_the_air = false
	_visual.position = _rest
	_set_solid(true)
	_motes.emitting = false
	_ripple(3.8, 0.6, SAND, PALE_GOLD, AMBER)
	_ripple(2.3, 0.4, GOLD, PALE_GOLD, AMBER)
	_burst(Vector3.UP * 0.3, Vector3.UP, 82.0, 46, 9.0, 0.22, GOLD)
	_burst(Vector3.UP * 0.15, Vector3.UP * 0.2, 180.0, 34, 6.5, 0.34, SAND)
	_burst(Vector3.UP * 1.2, Vector3.UP, 50.0, 20, 11.0, 0.16, PALE_GOLD)
	var feel_at := global_position + Vector3.UP
	CharmFeel.shake(self, LAND_SHAKE_PIXELS, LAND_SHAKE_SECONDS)
	CharmFeel.hitstop(self, LAND_STOP_SECONDS)
	CharmFeel.flash(self, GOLD, 0.14, 0.2)
	CharmFeel.shockwave(self, feel_at, GOLD, 260.0, 0.018, 0.5)
	CharmFeel.sound(self, THUD_SOUND, global_position, -1.0, 0.55)
	CharmFeel.sound(self, UI_SOUNDS.CHARM_REVEAL, global_position, -4.0, 1.12)
	_light.light_energy = LIGHT_ENERGY * 1.8
	create_tween().tween_property(_light, "light_energy", LIGHT_ENERGY * 0.3, 0.7)
	_halo.burst()
	_shimmer()

	# Slam flat, spring tall into a little hop, then wobble to rest.
	var bounce := create_tween()
	bounce.tween_property(_visual, "scale", _rest_scale * LAND_SQUASH, SQUASH_SECONDS)
	bounce.tween_property(_visual, "scale", _rest_scale * Vector3(0.9, 1.14, 0.9), HOP_SECONDS)
	bounce.parallel().tween_property(_visual, "position:y", _rest.y + HOP_METERS, HOP_SECONDS)
	bounce.tween_property(_visual, "position:y", _rest.y, HOP_SECONDS * 0.8).set_ease(Tween.EASE_IN)
	(
		bounce
		. tween_property(_visual, "scale", _rest_scale, REBOUND_SECONDS)
		. from(_rest_scale * Vector3(1.16, 0.84, 1.16))
		. set_trans(Tween.TRANS_ELASTIC)
		. set_ease(Tween.EASE_OUT)
	)
	landed.emit()


## A slow glitter that keeps drawing the eye until the chest is opened.
func _shimmer() -> void:
	_motes = _make_particles(14, 1.4, 0.15, 0.6, 0.15)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(1.1, 0.9, 0.4)
	_motes.position = Vector3(0.0, 1.2, 0.3)
	_motes.direction = Vector3.UP
	_motes.spread = 25.0
	_motes.gravity = Vector3(0.0, 0.5, 0.0)
	_motes.randomness = 1.0
	add_child(_motes)
	_motes.emitting = true


func _on_chest_opened() -> void:
	if _in_the_air:
		# Broken by something other than a swing: drop the show and stand the chest up.
		_visual.position = _rest
		_visual.scale = _rest_scale
		_show_chest(true)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if is_instance_valid(_motes):
		_motes.emitting = false
	var fade := create_tween().set_parallel().set_ignore_time_scale(true)
	for part: Node3D in [_halo, _shadow]:
		if is_instance_valid(part):
			fade.tween_property(part, "scale", Vector3(0.01, 0.01, 0.01), HALO_FADE_SECONDS)
	if is_instance_valid(_light):
		fade.tween_property(_light, "light_energy", 0.0, HALO_FADE_SECONDS)
	fade.tween_interval(HALO_FADE_SECONDS)
	fade.chain().tween_callback(queue_free)


# The ground shadows are siblings of the art, so they are hidden along with it.
func _show_chest(shown: bool) -> void:
	_visual.visible = shown
	for shadow_name: String in ["GroundShadow", "ContactShadow"]:
		var shadow := _chest.get_node_or_null(shadow_name) as Node3D
		if shadow != null:
			shadow.visible = shown


## The chest takes hits and blocks the way only once it has landed.
func _set_solid(solid: bool) -> void:
	var hurtbox := _chest.get_node_or_null("HurtBox") as HurtBox
	if hurtbox != null:
		hurtbox.enabled = solid
		hurtbox.set_deferred("monitorable", solid)
	var body := _chest.get_node_or_null("MovementBody/CollisionShape3D") as CollisionShape3D
	if body != null:
		body.set_deferred("disabled", not solid)


func _make_shadow() -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _soft_dot()
	material.albedo_color = Color(0.1, 0.05, 0.02, 0.55)
	var plane := PlaneMesh.new()
	plane.size = Vector2(SHADOW_RADIUS_METERS * 2.0, SHADOW_RADIUS_METERS * 1.4)
	plane.material = material
	var shadow := MeshInstance3D.new()
	shadow.mesh = plane
	shadow.position = Vector3(0.0, 0.04, 0.0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	return shadow


func _ripple(radius: float, seconds: float, body: Color, foam: Color, ink: Color) -> void:
	var material := ShaderMaterial.new()
	material.shader = RIPPLE_SHADER
	material.set_shader_parameter(&"body_color", body)
	material.set_shader_parameter(&"foam_color", foam)
	material.set_shader_parameter(&"ink_color", ink)
	material.set_shader_parameter(&"seed", randf() * 100.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var ring := MeshInstance3D.new()
	ring.mesh = plane
	ring.material_override = material
	ring.position = Vector3(0.0, 0.07, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var tween := ring.create_tween()
	tween.tween_method(
		func(value: float) -> void: material.set_shader_parameter(&"progress", value),
		0.0,
		1.0,
		seconds
	)
	tween.tween_callback(ring.queue_free)


func _burst(
	at: Vector3,
	direction: Vector3,
	spread: float,
	count: int,
	speed: float,
	size: float,
	color: Color
) -> void:
	var sparks := _make_particles(count, 0.75, speed * 0.35, speed, size, color)
	sparks.one_shot = true
	sparks.explosiveness = 0.97
	sparks.position = at
	sparks.direction = direction.normalized()
	sparks.spread = spread
	sparks.gravity = Vector3(0.0, -14.0, 0.0)
	add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


func _make_particles(
	count: int, lifetime: float, slowest: float, fastest: float, size: float, color: Color = GOLD
) -> CPUParticles3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _soft_dot()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.2))
	shrink.add_point(Vector2(0.2, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	colors.colors = PackedColorArray([PALE_GOLD, color, Color(color, 0.0)])
	var particles := CPUParticles3D.new()
	particles.mesh = quad
	particles.amount = count
	particles.lifetime = lifetime
	particles.emitting = false
	particles.initial_velocity_min = slowest
	particles.initial_velocity_max = fastest
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.4
	particles.scale_amount_curve = shrink
	particles.color_ramp = colors
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles


static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		gradient.colors = PackedColorArray(
			[Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)]
		)
		_dot = GradientTexture2D.new()
		_dot.gradient = gradient
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 48
		_dot.height = 48
	return _dot
