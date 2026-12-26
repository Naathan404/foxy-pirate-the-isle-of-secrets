extends RefCounted
## Broken ground, mist and a pressure wave where Seraphina's heavy body lands. Deals no damage.

const CRACK_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_ground_cracks.gdshader")
const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")

const CRACK_RENDER_PRIORITY := 110
const CRACK_LIFT_METERS := 0.045
const CRACK_GROW_SECONDS := 0.14
const CRACK_FADE_SECONDS := 0.9
# The mist takes on a little of the color of the blow.
const GLOW_IN_MIST := 0.22
const SCREEN_WAVE_SECONDS := 0.42
const SCREEN_WAVE_STRENGTH := 0.018
const SCREEN_WAVE_PIXELS := 420.0
const SCREEN_WAVE_TINT := Color.BLACK


static func body_slam(
	parent: Node, at: Vector3, radius: float, glow: Color, heavy: bool = false
) -> void:
	## Cracks and mist stay inside the radius that was warned about and that hurts.
	if not _can_spawn(parent):
		return
	var cracks := add_cracks(parent, at, radius, glow)
	var material := cracks.material_override as ShaderMaterial
	var tween := cracks.create_tween()
	tween.tween_property(material, "shader_parameter/growth", 1.0, CRACK_GROW_SECONDS)
	tween.tween_property(material, "shader_parameter/glow_strength", 0.0, CRACK_FADE_SECONDS)
	tween.tween_property(material, "shader_parameter/fade", 1.0, CRACK_FADE_SECONDS)
	tween.tween_callback(cracks.queue_free)
	var tint := MIST.IMPACT_COLOR.lerp(Color(glow, MIST.IMPACT_COLOR.a), GLOW_IN_MIST)
	MIST.mist_burst(parent, at, radius, tint)
	if heavy:
		var waves := parent.get_node_or_null("/root/ShockwaveController")
		if waves != null:
			waves.call(
				"request_world", at, SCREEN_WAVE_SECONDS, SCREEN_WAVE_STRENGTH,
				SCREEN_WAVE_TINT, SCREEN_WAVE_PIXELS
			)


static func add_cracks(parent: Node, at: Vector3, radius: float, glow: Color) -> MeshInstance3D:
	## Closed cracks. The caller opens them through the "growth" shader parameter.
	var material := ShaderMaterial.new()
	material.shader = CRACK_SHADER
	# Above the mud and mist painted on the ground, below the attack warnings.
	material.render_priority = CRACK_RENDER_PRIORITY
	material.set_shader_parameter(&"glow_color", glow)
	material.set_shader_parameter(&"glow_strength", 1.0)
	material.set_shader_parameter(&"growth", 0.0)
	material.set_shader_parameter(&"fade", 0.0)
	material.set_shader_parameter(&"seed", randf() * 10.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var cracks := MeshInstance3D.new()
	cracks.name = "SeraphinaGroundCracks"
	cracks.mesh = plane
	cracks.material_override = material
	cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cracks)
	cracks.global_position = at + Vector3.UP * CRACK_LIFT_METERS
	return cracks


static func _can_spawn(parent: Node) -> bool:
	return (
		is_instance_valid(parent) and parent.is_inside_tree()
		and not parent.is_queued_for_deletion()
	)
