class_name ParticleShaderKeeper
extends RefCounted
## Keeps the shader of a half-configured particle material alive.
##
## Assigning a ParticleProcessMaterial to an emitter builds its shader at once. Helpers that
## return an emitter for their caller to finish (colour ramp, orbit...) therefore build one shader
## for the unfinished material, which Godot drops as soon as the caller changes it: about 3 ms
## lost per emitter, on every shot. EnemyEffectWarmup only keeps the finished materials.

## One material per emission shape: the helpers set no other feature that changes the shader.
static var _kept: Dictionary[ParticleProcessMaterial.EmissionShape, ParticleProcessMaterial] = {}


## Call right before assigning the unfinished `process` to its emitter.
static func keep(process: ParticleProcessMaterial) -> void:
	if _kept.has(process.emission_shape):
		return
	var copy := process.duplicate() as ParticleProcessMaterial
	# Reading the RID builds the shader now; without it the copy would hold none.
	copy.get_rid()
	_kept[process.emission_shape] = copy
