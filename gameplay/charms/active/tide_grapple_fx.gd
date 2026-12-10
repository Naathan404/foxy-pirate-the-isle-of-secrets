class_name TideGrappleFx
extends Node3D
## All the spectacle of Tide Grapple: the cast burst, the water coiling round the chain, the
## hook's wake, the impact crown, the reel-in and the catch. Presentation only; damage, pulls
## and timing stay with `TideGrappleAttack`. Anything that must outlive the cast is parented
## next to the attack and frees itself.

enum Hit { MISS, FOE, REEL_SELF, PROP }

const RIBBON_SHADER: Shader = preload("res://gameplay/charms/active/tide_ribbon.gdshader")
const RIPPLE_SHADER: Shader = preload("res://gameplay/charms/active/tide_ripple.gdshader")
const SPLASH_SHADER: Shader = preload("res://gameplay/charms/active/tide_splash.gdshader")
const GEYSER_SOUND: AudioStream = preload("res://assets/audio/world/water_geyser.wav")
const TIDE := Color(0.0, 0.66, 1.0)
const DEEP := Color(0.0, 0.27, 0.78)
const FOAM := Color(0.92, 1.0, 1.0)
const GROUND_LIFT_METERS := 0.06
const GHOST_HOLD := Color(0.3, 0.88, 1.0, 0.76)

## Twin streams coiling round the chain.
const COIL_SEGMENTS := 28
const COIL_TURNS_PER_METER := 0.55
const COIL_RADIUS_METERS := 0.46
const COIL_SPIN := 17.0
const COIL_WIDTH_METERS := 0.27
const AURA_WIDTH_METERS := 0.9
## The taut chain keeps thrumming for a moment after it bites.
const THRUM_METERS := 0.42
const THRUM_DECAY := 9.0
const TRAIL_POINTS := 16
const TRAIL_WIDTH_METERS := 1.25
const WAKE_SPACING_METERS := 1.15
const GHOST_EVERY_SECONDS := 0.035
const GHOST_FADE_SECONDS := 0.36
const GHOST_OPAQUE_ALPHA := 0.5

const CAST_SHAKE_PIXELS := 4.0
const HIT_SHAKE_PIXELS := 10.0
const HIT_SHAKE_SECONDS := 0.24
const HIT_STOP_SECONDS := 0.075
const PROP_STOP_SECONDS := 0.045
const ARRIVE_SHAKE_PIXELS := 6.0
const HIT_SHOCKWAVE_PIXELS := 300.0
const SPLASH_SECONDS := 0.72
const SPLASH_FRONT_METERS := 0.5
const LIGHT_ENERGY := 3.2
const WARMUP_REACH_METERS := 3.0
const WARMUP_SECONDS := 0.5

static var _dot: GradientTexture2D

var _actor: Node3D
var _coils: Array[ImmediateMesh] = []
var _aura := ImmediateMesh.new()
var _trail := ImmediateMesh.new()
var _materials: Array[ShaderMaterial] = []
var _hook_glow: Sprite3D
var _hook_light: OmniLight3D
var _hook_spray: CPUParticles3D
var _history: Array[Vector3] = []
var _age := 0.0
var _bite_age := -1.0
var _hit := Hit.MISS
var _ghost_clock := 0.0
var _last_wake := Vector3.INF
var _last_feet := Vector3.INF
var _fade := 1.0


func _ready() -> void:
	for index in 2:
		var mesh := ImmediateMesh.new()
		_coils.append(mesh)
		_add_ribbon(mesh, TIDE if index == 0 else DEEP, 11.0 + index * 3.0)
	_add_ribbon(_aura, DEEP, 6.0, 0.42)
	_add_ribbon(_trail, TIDE, 14.0)
	_hook_glow = _make_glow(TIDE, 1.9)
	add_child(_hook_glow)
	_hook_light = OmniLight3D.new()
	_hook_light.light_color = TIDE
	_hook_light.omni_range = 5.5
	_hook_light.light_energy = LIGHT_ENERGY * 0.6
	add_child(_hook_light)
	_hook_spray = _make_droplets(26, 0.45, 0.8, 2.6, 0.16)
	_hook_spray.one_shot = false
	_hook_spray.explosiveness = 0.0
	_hook_spray.local_coords = false
	add_child(_hook_spray)
	_hook_spray.emitting = true


## Draws one of every look the grapple makes, with no sound, shake or flash, for the
## loading-screen warmup. The node must sit one level below the node that holds the splashes.
func build_warmup_visuals() -> void:
	var hand := Vector3.ZERO
	var hook := Vector3.RIGHT * WARMUP_REACH_METERS
	_draw_coils(hand, hook, 0.0)
	_history.assign([hook, hook + Vector3.UP * 0.1, hook + Vector3.UP * 0.2])
	_draw_trail(hook, true)
	_ripple(hand, 1.0, WARMUP_SECONDS)
	_splash(hand, 1.0, 1.0)
	_burst_droplets(hand, Vector3.UP, 30.0, 8, 2.0, 0.15)
	_flare(hand, 1.0, WARMUP_SECONDS)
	_flash_light(hand, LIGHT_ENERGY, WARMUP_SECONDS)


## The anchor leaves Foxy's hand: water erupts at their feet and sprays back from the throw.
func cast(actor: Node3D, hand: Vector3, direction: Vector3) -> void:
	_actor = actor
	var feet := _ground_under(actor.global_position)
	_ripple(feet, 2.7, 0.5)
	_burst_droplets(hand, -direction + Vector3.UP * 0.5, 34.0, 30, 7.5, 0.25)
	_burst_droplets(hand, direction, 12.0, 18, 14.0, 0.13)
	_flare(hand, 2.6, 0.18)
	CharmFeel.shake(self, CAST_SHAKE_PIXELS, 0.12)
	CharmFeel.flash(self, TIDE, 0.06, 0.1)
	CharmFeel.shockwave(self, hand, TIDE, 110.0, 0.008, 0.3)
	CharmFeel.sound(self, CharmFeel.WHOOSH_SOUND, hand, -2.0, 0.78)
	CharmFeel.sound(self, GEYSER_SOUND, hand, -13.0, 1.75)


## Called every physics step of the flight with where the hand and the hook are.
func fly(delta: float, hand: Vector3, hook: Vector3, outbound: bool, returning: bool) -> void:
	_age += delta
	if _bite_age >= 0.0:
		_bite_age += delta
	if returning:
		_fade = maxf(0.0, _fade - delta * 3.2)
	var thrum := 0.0
	if _bite_age >= 0.0:
		thrum = THRUM_METERS * exp(-_bite_age * THRUM_DECAY) * sin(_bite_age * 90.0)
	_draw_coils(hand, hook, thrum)
	_draw_trail(hook, outbound or returning)
	for material in _materials:
		material.set_shader_parameter(&"strength", material.get_meta(&"base") * _fade)
		# Pulses race out with the throw and back toward Foxy while reeling.
		material.set_shader_parameter(
			&"flow_speed", absf(material.get_meta(&"speed")) * (1.0 if outbound else -1.0)
		)
	_hook_glow.global_position = hook
	_hook_glow.scale = Vector3.ONE * (1.0 + sin(_age * 34.0) * 0.12) * _fade
	_hook_light.global_position = hook + Vector3.UP * 0.3
	_hook_light.light_energy = LIGHT_ENERGY * 0.6 * _fade
	_hook_spray.global_position = hook
	_hook_spray.emitting = _fade > 0.5
	if outbound:
		_leave_wake(hook)
	elif _bite_age >= 0.0 and not returning:
		_reel(delta, hook)


## The anchor arrives. `hit` decides how hard the sea answers.
func strike(at: Vector3, hit: Hit) -> void:
	_hit = hit
	var ground := _ground_under(at)
	if hit == Hit.MISS:
		_ripple(ground, 1.5, 0.42)
		_splash(ground, 2.6, 2.0)
		_burst_droplets(at, Vector3.UP, 55.0, 22, 5.0, 0.15)
		CharmFeel.shake(self, 2.5, 0.1)
		CharmFeel.sound(self, GEYSER_SOUND, at, -11.0, 1.5)
		return
	_bite_age = 0.0
	var heavy := hit == Hit.FOE
	_ripple(ground, 4.6, 0.66)
	_ripple(ground, 2.8, 0.42)
	_splash(
		ground + _forward_of_camera() * SPLASH_FRONT_METERS,
		5.8 if heavy else 4.6,
		4.8 if heavy else 3.7
	)
	_burst_droplets(at, Vector3.UP, 78.0, 80 if heavy else 50, 11.0, 0.3)
	_burst_droplets(at, Vector3.UP * 0.15, 180.0, 36, 14.0, 0.18)
	_flare(at, 4.6 if heavy else 3.4, 0.22)
	_flash_light(at, LIGHT_ENERGY * 2.2, 0.35)
	CharmVfx.spawn(get_parent().get_parent(), ground, TIDE, 2.2, 0.75, CharmVfx.Style.ANCHOR)
	_star_burst(at, 2.5 if heavy else 1.9)
	CharmFeel.shake(self, HIT_SHAKE_PIXELS if heavy else HIT_SHAKE_PIXELS * 0.7, HIT_SHAKE_SECONDS)
	CharmFeel.flash(self, TIDE, 0.17 if heavy else 0.1, 0.16)
	CharmFeel.shockwave(self, at, TIDE, HIT_SHOCKWAVE_PIXELS, 0.022, 0.5)
	CharmFeel.hitstop(self, HIT_STOP_SECONDS if heavy else PROP_STOP_SECONDS)
	CharmFeel.sound(self, CharmFeel.IMPACT_SOUND, at, -1.0, 0.72)
	CharmFeel.sound(self, GEYSER_SOUND, at, -4.0, 1.15)
	if heavy or hit == Hit.REEL_SELF:
		CharmFeel.sound(self, CharmFeel.HIT_SOUND, at, -4.0, 0.62)


## The reel is over: whoever was pulled lands in a last slap of water.
func land() -> void:
	if _bite_age < 0.0 or _hit == Hit.PROP or not is_instance_valid(_actor):
		return
	var feet := _ground_under(_actor.global_position)
	_ripple(feet, 2.5, 0.48)
	_splash(feet - _forward_of_camera() * SPLASH_FRONT_METERS, 3.4, 1.6)
	_burst_droplets(feet + Vector3.UP * 0.3, Vector3.UP, 75.0, 28, 6.0, 0.16)
	CharmFeel.shake(self, ARRIVE_SHAKE_PIXELS, 0.16)
	CharmFeel.shockwave(self, feet + Vector3.UP * 0.6, TIDE, 150.0, 0.012, 0.38)
	CharmFeel.sound(self, CharmFeel.IMPACT_SOUND, feet, -6.0, 1.05)


## The anchor snaps back into Foxy's grip.
func caught(hand: Vector3) -> void:
	_burst_droplets(hand, Vector3.UP, 180.0, 14, 3.5, 0.12)
	_flare(hand, 1.7, 0.16)
	CharmFeel.shake(self, 2.0, 0.08)
	CharmFeel.sound(self, CharmFeel.TICK_SOUND, hand, -4.0, 0.85)


func _leave_wake(hook: Vector3) -> void:
	var under := _ground_under(hook)
	if _last_wake == Vector3.INF:
		_last_wake = under
		return
	if _last_wake.distance_to(under) < WAKE_SPACING_METERS:
		return
	_last_wake = under
	_ripple(under, 1.3, 0.42)
	_burst_droplets(under + Vector3.UP * 0.1, Vector3.UP, 40.0, 6, 3.6, 0.12)


## While the chain hauls: after-images and a wake behind Foxy, or foam dragged under a foe.
func _reel(delta: float, hook: Vector3) -> void:
	if not is_instance_valid(_actor):
		return
	var dragged := _actor.global_position if _hit == Hit.REEL_SELF else hook
	var under := _ground_under(dragged)
	if (
		_hit != Hit.PROP
		and (
			_last_feet == Vector3.INF or _last_feet.distance_to(under) >= WAKE_SPACING_METERS * 0.8
		)
	):
		_last_feet = under
		_ripple(under, 1.35, 0.36)
		_burst_droplets(under + Vector3.UP * 0.2, Vector3.UP, 60.0, 9, 4.2, 0.14)
	if _hit != Hit.REEL_SELF:
		return
	_ghost_clock -= delta
	if _ghost_clock <= 0.0:
		_ghost_clock = GHOST_EVERY_SECONDS
		_after_image()


## Freezes Foxy's current picture where they are, tinted like the tide, and fades it.
func _after_image() -> void:
	for node: Node in _actor.find_children("*", "SpriteBase3D", true, false):
		var sprite := node as SpriteBase3D
		if not sprite.is_visible_in_tree() or sprite.modulate.a < GHOST_OPAQUE_ALPHA:
			continue
		var ghost: SpriteBase3D
		if sprite is Sprite3D and (sprite as Sprite3D).texture != null:
			var still := Sprite3D.new()
			var source := sprite as Sprite3D
			still.texture = source.texture
			still.hframes = source.hframes
			still.vframes = source.vframes
			still.frame = source.frame
			still.region_enabled = source.region_enabled
			still.region_rect = source.region_rect
			ghost = still
		elif sprite is AnimatedSprite3D:
			var source := sprite as AnimatedSprite3D
			var frame := source.sprite_frames.get_frame_texture(source.animation, source.frame)
			if frame == null:
				continue
			var still := Sprite3D.new()
			still.texture = frame
			ghost = still
		else:
			continue
		ghost.pixel_size = sprite.pixel_size
		ghost.offset = sprite.offset
		ghost.centered = sprite.centered
		ghost.flip_h = sprite.flip_h
		ghost.billboard = sprite.billboard
		ghost.shaded = false
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		ghost.modulate = GHOST_HOLD
		_world().add_child(ghost)
		ghost.global_transform = sprite.global_transform
		var tween := ghost.create_tween()
		tween.tween_property(ghost, "modulate", Color(DEEP, 0.0), GHOST_FADE_SECONDS)
		tween.tween_callback(ghost.queue_free)


func _draw_coils(hand: Vector3, hook: Vector3, thrum: float) -> void:
	for mesh in _coils:
		mesh.clear_surfaces()
	_aura.clear_surfaces()
	var span := hook - hand
	var length := span.length()
	if length < 0.35 or _fade <= 0.0:
		return
	var along := span / length
	var view := _view_axis()
	var side := view.cross(along).normalized()
	if side.is_zero_approx():
		side = Vector3.UP
	var lift := along.cross(side).normalized()
	var spine: Array[Vector3] = []
	var first: Array[Vector3] = []
	var second: Array[Vector3] = []
	for index in COIL_SEGMENTS + 1:
		var f := float(index) / COIL_SEGMENTS
		# Pinched at both ends, so the streams grow out of the hand and into the hook.
		var belly := sin(f * PI)
		var point := hand + span * f + side * sin(f * PI * 3.0) * thrum * belly
		spine.append(point)
		var phase := f * length * COIL_TURNS_PER_METER * TAU - _age * COIL_SPIN
		var radius := COIL_RADIUS_METERS * pow(belly, 0.5)
		first.append(point + (side * sin(phase) + lift * cos(phase)) * radius)
		second.append(point - (side * sin(phase) + lift * cos(phase)) * radius)
	_ribbon(_coils[0], first, COIL_WIDTH_METERS, false)
	_ribbon(_coils[1], second, COIL_WIDTH_METERS, false)
	_ribbon(_aura, spine, AURA_WIDTH_METERS, false)


func _draw_trail(hook: Vector3, moving: bool) -> void:
	if moving:
		_history.push_front(hook)
	if not moving or _history.size() > TRAIL_POINTS:
		_history.pop_back()
	_trail.clear_surfaces()
	if _history.size() > 1:
		_ribbon(_trail, _history, TRAIL_WIDTH_METERS, true)


## Builds a camera-facing strip through `points`; `tapered` thins it toward the far end.
func _ribbon(mesh: ImmediateMesh, points: Array[Vector3], width: float, tapered: bool) -> void:
	var view := _view_axis()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var travelled := 0.0
	var last := points.size() - 1
	for index in points.size():
		if index > 0:
			travelled += points[index - 1].distance_to(points[index])
		var tangent := points[mini(index + 1, last)] - points[maxi(index - 1, 0)]
		var across := view.cross(tangent).normalized()
		if across.is_zero_approx():
			across = Vector3.UP
		var t := float(index) / last
		var taper := 1.0 - t if tapered else clampf(sin(t * PI) * 2.2, 0.0, 1.0)
		var half := across * width * 0.5 * (taper if tapered else maxf(0.25, taper))
		for edge in 2:
			mesh.surface_set_color(Color(1.0, 1.0, 1.0, clampf(taper + 0.12, 0.0, 1.0)))
			mesh.surface_set_uv(Vector2(travelled, float(edge)))
			mesh.surface_add_vertex(points[index] + (half if edge == 0 else -half))
	mesh.surface_end()


func _add_ribbon(mesh: ImmediateMesh, color: Color, speed: float, strength: float = 0.95) -> void:
	var material := ShaderMaterial.new()
	material.shader = RIBBON_SHADER
	material.set_shader_parameter(&"body_color", color)
	material.set_shader_parameter(&"core_color", FOAM)
	material.set_shader_parameter(&"strength", strength)
	material.set_meta(&"base", strength)
	material.set_meta(&"speed", speed)
	_materials.append(material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## A ring of surf spreading across the ground.
func _ripple(at: Vector3, radius: float, seconds: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	_play_quad(plane, RIPPLE_SHADER, at, seconds)


## A crown of water bursting upward.
func _splash(at: Vector3, width: float, height: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.center_offset = Vector3(0.0, height * 0.5, 0.0)
	_play_quad(quad, SPLASH_SHADER, at, SPLASH_SECONDS)


func _play_quad(mesh: Mesh, shader: Shader, at: Vector3, seconds: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"seed", randf() * 100.0)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_world().add_child(instance)
	instance.global_position = at
	var tween := instance.create_tween()
	tween.tween_method(
		func(value: float) -> void: material.set_shader_parameter(&"progress", value),
		0.0,
		1.0,
		seconds
	)
	tween.tween_callback(instance.queue_free)


func _burst_droplets(
	at: Vector3, direction: Vector3, spread: float, count: int, speed: float, size: float
) -> void:
	var drops := _make_droplets(count, 0.55, speed * 0.4, speed, size)
	drops.direction = direction.normalized()
	drops.spread = spread
	_world().add_child(drops)
	drops.global_position = at
	drops.emitting = true
	drops.finished.connect(drops.queue_free)


func _make_droplets(
	count: int, lifetime: float, slowest: float, fastest: float, size: float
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
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.65, 0.75))
	shrink.add_point(Vector2(1.0, 0.0))
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	colors.colors = PackedColorArray([FOAM, TIDE, Color(DEEP, 0.0)])
	var drops := CPUParticles3D.new()
	drops.mesh = quad
	drops.amount = count
	drops.lifetime = lifetime
	drops.one_shot = true
	drops.explosiveness = 0.96
	drops.emitting = false
	drops.gravity = Vector3(0.0, -15.0, 0.0)
	drops.initial_velocity_min = slowest
	drops.initial_velocity_max = fastest
	drops.scale_amount_min = 0.55
	drops.scale_amount_max = 1.45
	drops.scale_amount_curve = shrink
	drops.color_ramp = colors
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = 0.18
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return drops


func _make_glow(color: Color, diameter: float) -> Sprite3D:
	var glow := Sprite3D.new()
	glow.texture = _soft_dot()
	glow.pixel_size = diameter / glow.texture.get_width()
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shaded = false
	glow.modulate = Color(color, 0.72)
	glow.render_priority = -1
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return glow


## A quick blot of light that swells and vanishes.
func _flare(at: Vector3, diameter: float, seconds: float) -> void:
	var flare := _make_glow(FOAM.lerp(TIDE, 0.4), diameter)
	flare.render_priority = 1
	_world().add_child(flare)
	flare.global_position = at
	flare.scale = Vector3.ONE * 0.35
	var tween := flare.create_tween().set_parallel().set_ignore_time_scale(true)
	tween.tween_property(flare, "scale", Vector3.ONE * 1.15, seconds)
	tween.tween_property(flare, "modulate:a", 0.0, seconds * 1.4)
	tween.chain().tween_callback(flare.queue_free)


## Four long rays crossing at the point of impact, the "bite" of the anchor.
func _star_burst(at: Vector3, reach: float) -> void:
	var view := _view_axis()
	var right := Vector3.UP.cross(view).normalized()
	var up := view.cross(right).normalized()
	var tilt := randf_range(-0.3, 0.3)
	for index in 4:
		var angle := tilt + PI * index / 4.0
		var axis := right * cos(angle) + up * sin(angle)
		var long := reach * (1.0 if index % 2 == 0 else 0.62)
		CharmVfx.streak(
			_world(), at - axis * long, at + axis * long, FOAM.lerp(TIDE, 0.45), 0.34, 0.2
		)


func _flash_light(at: Vector3, energy: float, seconds: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = TIDE
	light.omni_range = 9.0
	light.light_energy = energy
	_world().add_child(light)
	light.global_position = at + Vector3.UP
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, seconds)
	tween.tween_callback(light.queue_free)


## The room, so that splashes survive the cast that made them.
func _world() -> Node:
	return get_parent().get_parent()


func _ground_under(point: Vector3) -> Vector3:
	var height := _actor.global_position.y if is_instance_valid(_actor) else point.y
	return Vector3(point.x, height + GROUND_LIFT_METERS, point.z)


## Along the ground, toward the viewer.
func _forward_of_camera() -> Vector3:
	var flat := _view_axis()
	flat.y = 0.0
	return flat.normalized() if not flat.is_zero_approx() else Vector3.BACK


func _view_axis() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_basis.z if is_instance_valid(camera) else Vector3.UP


static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
		gradient.colors = PackedColorArray(
			[Color(1, 1, 1, 1), Color(1, 1, 1, 0.72), Color(1, 1, 1, 0)]
		)
		_dot = GradientTexture2D.new()
		_dot.gradient = gradient
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 48
		_dot.height = 48
	return _dot
