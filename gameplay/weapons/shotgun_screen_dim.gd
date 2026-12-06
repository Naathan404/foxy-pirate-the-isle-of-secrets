class_name ShotgunScreenDim
extends CanvasLayer
## Darkens the edges of the world while the broadside charges so its fire reads against bright
## sand. Sits under the HUD, ignores input and fades out in real time through slow motion.

const SHADER_CODE := """shader_type canvas_item;
uniform float strength = 0.0;
uniform vec4 tint : source_color = vec4(0.09, 0.03, 0.05, 1.0);
void fragment() {
	float edge = smoothstep(0.12, 0.85, distance(UV, vec2(0.5)));
	COLOR = vec4(tint.rgb, strength * mix(0.45, 1.0, edge));
}
"""
const WORLD_OVERLAY_LAYER := 0
const MIN_TIME_SCALE := 0.05

var _material := ShaderMaterial.new()
var _strength := 0.0
var _fade_per_second := 0.0


static func create(parent: Node) -> ShotgunScreenDim:
	var dim := ShotgunScreenDim.new()
	dim.name = "ShotgunScreenDim"
	dim.layer = WORLD_OVERLAY_LAYER
	var shader := Shader.new()
	shader.code = SHADER_CODE
	dim._material.shader = shader
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.material = dim._material
	dim.add_child(rect)
	parent.add_child(dim)
	dim.set_strength(0.0)
	return dim


func set_strength(value: float) -> void:
	_strength = clampf(value, 0.0, 1.0)
	_material.set_shader_parameter("strength", _strength)


## Fades the darkness away over `seconds`, then frees the layer.
func release(seconds: float) -> void:
	_fade_per_second = maxf(0.01, _strength) / maxf(0.01, seconds)


func _process(delta: float) -> void:
	if _fade_per_second <= 0.0:
		return
	var real_delta := delta / maxf(MIN_TIME_SCALE, Engine.time_scale)
	set_strength(_strength - real_delta * _fade_per_second)
	if _strength <= 0.0:
		queue_free()
