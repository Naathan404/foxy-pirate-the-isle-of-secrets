class_name SpineGroundDepth
extends RefCounted
## Keeps below-root Spine artwork above its foot plane without disabling scene occlusion.
## Native Spine shadow passes remain untouched; normal and additive batches share the fix.

const NORMAL_SHADER: Shader = preload("res://world/effects/spine_ground_depth.gdshader")
const ADDITIVE_SHADER: Shader = preload("res://world/effects/spine_ground_depth_additive.gdshader")


static func apply_to(spine: Node3D) -> void:
	var normal := ShaderMaterial.new()
	normal.shader = NORMAL_SHADER
	spine.set("normal_material", normal)
	var additive := ShaderMaterial.new()
	additive.shader = ADDITIVE_SHADER
	spine.set("additive_material", additive)
