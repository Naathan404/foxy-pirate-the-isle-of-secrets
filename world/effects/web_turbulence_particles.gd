class_name WebTurbulenceParticles
extends GPUParticles3D
## GPU particles whose turbulence becomes a cheaper swirl in the Web build.
##
## WebGL compiles the turbulence variant of the particle shader in 11-15 s on first use,
## freezing the first draw of a room. Other platforms keep the real turbulence.

const WEB_FEATURE := "web"
## Sideways acceleration per m/s of velocity that turbulence would have redirected (1/s).
const SWIRL_PER_REDIRECTED_SPEED := 2.0
## Fast emitters would be flung apart by a stronger swirl, since it adds speed.
const MAX_SWIRL_METERS_PER_SECOND_SQUARED := 0.5


func _enter_tree() -> void:
	use_cheap_motion_on_web(self)


## For particles built in code: call after assigning their process material.
static func use_cheap_motion_on_web(particles: GPUParticles3D) -> void:
	if not OS.has_feature(WEB_FEATURE):
		return
	var process := particles.process_material as ParticleProcessMaterial
	if process == null or not process.turbulence_enabled:
		return
	# Scene materials are shared between instances; leave the original untouched.
	process = process.duplicate() as ParticleProcessMaterial
	replace_turbulence(process)
	particles.process_material = process


## Turbulence bends each particle's velocity towards a noise field. A random tangential
## acceleration, which the base particle shader already has, gives a similar wandering path.
## Strong turbulence also holds particles together; do not use this where that shape matters
## (the Mushroom spore stream keeps its turbulence, since its cloud marks the poison area).
static func replace_turbulence(process: ParticleProcessMaterial) -> void:
	var influence := (process.turbulence_influence_min + process.turbulence_influence_max) * 0.5
	var speed := (process.initial_velocity_min + process.initial_velocity_max) * 0.5
	var swirl := minf(
		speed * influence * SWIRL_PER_REDIRECTED_SPEED, MAX_SWIRL_METERS_PER_SECOND_SQUARED
	)
	process.turbulence_enabled = false
	process.tangential_accel_min = -swirl
	process.tangential_accel_max = swirl
