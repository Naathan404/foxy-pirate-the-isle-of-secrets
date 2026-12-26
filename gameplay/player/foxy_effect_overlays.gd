extends RefCounted
## Draws the soft effect slots of Foxy's Spine clips with their own see-through material.

const SPINE_SLOT_NODE_CLASS := "SpineSlotNode3D"
## Slots with glows, fades or parts below the feet. A new clip with soft art adds its slot here.
const SLOTS: Array[String] = [
	"Harpoon",
	"Harpoon_FX_1",
	"Harpoon_FX_2",
	"Harpoon_FX_3",
	"Harpoon_Impact",
	"Hit_FX",
	"Tired_Puff",
	"Spawn_FX",
	"Spawn_Circle",
	"Spawn_Ring",
	"Spawn_Beam",
	"Spawn_Burst",
	"Spawn_Glow",
	"Spawn_Swirl_B",
	"Spawn_Swirl_F",
	"Spawn_Motes_0",
	"Spawn_Motes_1",
	"Pickup_Aura",
	"Pickup_Burst",
	"Pickup_EyeGlow",
	"Pickup_Motes",
	"Fish_Steam_1",
	"Fish_Steam_2",
	"Fun_Blush",
	"Fun_Bubble",
]
## The body drops every pixel under half coverage to keep its ink edge clean, which would cut
## light beams, dust and steam to hard shapes. The runtime's `spine_apply_camera_depth` goes
## between head and body, so this cannot be a shader file of its own.
const SHADER_HEAD := """shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_disabled;
"""
const SHADER_BODY := """
uniform sampler2D spine_texture : repeat_disable;
// Pixels below the feet take the depth of the ground they cover, so the ground never cuts them.
uniform float ground_height = -1000.0;
varying vec4 spine_light_color;
varying vec3 world_position;

vec3 spine_srgb_to_linear(vec3 color) {
	return mix(pow((color + vec3(0.055)) / 1.055, vec3(2.4)), color / 12.92,
		lessThanEqual(color, vec3(0.04045)));
}

void vertex() {
	VERTEX = spine_apply_camera_depth(VERTEX, MODEL_MATRIX[3].xyz, MODEL_NORMAL_MATRIX[2],
		INV_VIEW_MATRIX[3].xyz);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	spine_light_color = CUSTOM0;
	if (!OUTPUT_IS_SRGB) {
		spine_light_color.rgb = spine_srgb_to_linear(spine_light_color.rgb);
	}
}

void fragment() {
	vec4 texel = texture(spine_texture, UV);
	// The atlas page is premultiplied.
	texel.rgb = clamp(texel.rgb / max(texel.a, 0.001), vec3(0.0), vec3(1.0));
	if (!OUTPUT_IS_SRGB) {
		texel.rgb = spine_srgb_to_linear(texel.rgb);
	}
	ALBEDO = texel.rgb * spine_light_color.rgb;
	ALPHA = texel.a * spine_light_color.a;
	if (ALPHA < 0.004) {
		discard;
	}
	vec3 view_ray = PROJECTION_MATRIX[3][3] > 0.5
		? -INV_VIEW_MATRIX[2].xyz
		: world_position - INV_VIEW_MATRIX[3].xyz;
	vec3 resting = world_position;
	if (world_position.y < ground_height && view_ray.y < -0.0001) {
		resting += view_ray * ((ground_height - world_position.y) / view_ray.y);
	}
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(resting, 1.0);
	float depth = clip.z / clip.w;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 0.5 + 0.5;
#endif
	DEPTH = depth;
}
"""

## Shared by every Foxy, so a new room does not compile it again.
static var _shader: Shader

## Per Foxy: each one stands on its own ground height.
var _material: ShaderMaterial


func attach(spine: Node3D) -> void:
	if _shader == null:
		_shader = _build_shader(spine.get_depth_shader_code())
	_material = ShaderMaterial.new()
	_material.shader = _shader
	var skeleton = spine.get_skeleton()
	for slot_name in SLOTS:
		if skeleton.find_slot(slot_name) == null:
			push_warning("Foxy's skeleton has no effect slot named %s." % slot_name)
			continue
		var overlay := ClassDB.instantiate(SPINE_SLOT_NODE_CLASS) as Node3D
		overlay.set("slot_name", slot_name)
		overlay.set("normal_material", _material)
		spine.add_child(overlay)


func set_ground_height(height: float) -> void:
	if _material != null:
		_material.set_shader_parameter("ground_height", height)


static func _build_shader(depth_code: String) -> Shader:
	var shader := Shader.new()
	shader.code = SHADER_HEAD + depth_code + SHADER_BODY
	return shader
