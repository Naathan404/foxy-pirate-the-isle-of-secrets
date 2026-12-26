class_name TurbulentParticles
extends GPUParticles3D
## GPU particles whose turbulence runs in one shader that all such effects share.
##
## Godot generates a separate shader for every kind of ParticleProcessMaterial with turbulence,
## and a graphics driver needs 2-15 s to compile each, freezing the first draw. This script hands
## the values of the material over to `turbulent_particles.gdshader`, which moves particles the
## same way and compiles as fast as plain ones. The material stays the one to edit.

const MOTION_SHADER := preload("res://world/effects/turbulent_particles.gdshader")
const EMISSION_SHAPES: Array[ParticleProcessMaterial.EmissionShape] = [
	ParticleProcessMaterial.EMISSION_SHAPE_SPHERE,
	ParticleProcessMaterial.EMISSION_SHAPE_BOX,
]


func _enter_tree() -> void:
	var process := process_material as ParticleProcessMaterial
	# Null once the particles have entered the tree before.
	if process != null:
		process_material = make_motion(process)


## For particles built in code: the material to use in place of `process`, which must have all of
## its values by then.
static func make_motion(process: ParticleProcessMaterial) -> ShaderMaterial:
	assert(_find_missing_setting(process).is_empty(), _find_missing_setting(process))
	var motion := ShaderMaterial.new()
	motion.shader = MOTION_SHADER
	for uniform: Dictionary in MOTION_SHADER.get_shader_uniform_list():
		var value: Variant = process.get(uniform["name"])
		if value != null:
			motion.set_shader_parameter(uniform["name"], value)
	motion.set_shader_parameter(&"limits_velocity", process.velocity_limit_curve != null)
	return motion


## Names a setting of `process` that the shared shader does not know, or returns an empty string.
static func _find_missing_setting(process: ParticleProcessMaterial) -> String:
	if process.emission_shape not in EMISSION_SHAPES:
		return "turbulent_particles.gdshader emits from a sphere or a box only"
	var known: Array[StringName] = [&"turbulence_enabled"]
	for uniform: Dictionary in MOTION_SHADER.get_shader_uniform_list():
		known.append(uniform["name"])
	var untouched := ParticleProcessMaterial.new()
	for property: Dictionary in ClassDB.class_get_property_list(&"ParticleProcessMaterial", true):
		var setting: StringName = property["name"]
		# Leaves out the pairs the Inspector shows, such as `angle` for `angle_min` and `angle_max`.
		if setting in known or not property["usage"] & PROPERTY_USAGE_STORAGE:
			continue
		if process.get(setting) != untouched.get(setting):
			return "turbulent_particles.gdshader does not have the setting '%s'" % setting
	return ""
