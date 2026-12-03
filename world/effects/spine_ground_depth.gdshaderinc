// Matches SpineSprite3D's atlas decoding and two-colour tint, with a ground-safe depth.
// Only depth is adjusted: the projected artwork and its animation stay untouched.
uniform sampler2D spine_texture : repeat_disable;
uniform bool spine_premultiplied_alpha = false;
uniform bool spine_camera_relative_depth = true;
uniform float spine_alpha_cutoff = 0.001;
uniform float ground_clearance_meters : hint_range(0.001, 0.1) = 0.025;

varying vec4 spine_light_color;
varying vec3 spine_dark_color;
varying float ground_world_y;
varying float layer_depth_meters;

vec3 spine_srgb_to_linear(vec3 color) {
	return mix(pow((color + vec3(0.055)) / 1.055, vec3(2.4)), color / 12.92,
		lessThanEqual(color, vec3(0.04045)));
}

void vertex() {
	if (spine_camera_relative_depth
		&& dot(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz, MODEL_NORMAL_MATRIX[2]) < 0.0) {
		VERTEX.z = -VERTEX.z;
	}
	ground_world_y = MODEL_MATRIX[3].y + ground_clearance_meters;
	layer_depth_meters = VERTEX.z * length(MODEL_MATRIX[2].xyz);
	spine_light_color = CUSTOM0;
	spine_dark_color = CUSTOM1.rgb;
	if (!OUTPUT_IS_SRGB) {
		spine_light_color.rgb = spine_srgb_to_linear(spine_light_color.rgb);
		spine_dark_color = spine_srgb_to_linear(spine_dark_color);
	}
}

void fragment() {
	vec4 tex = texture(spine_texture, UV);
	if (spine_premultiplied_alpha) {
		tex.rgb = tex.a > 0.000001 ? tex.rgb / tex.a : vec3(0.0);
	}
	if (!OUTPUT_IS_SRGB) tex.rgb = spine_srgb_to_linear(tex.rgb);
	ALBEDO = tex.rgb * spine_light_color.rgb + (vec3(1.0) - tex.rgb) * spine_dark_color;
	ALPHA = tex.a * spine_light_color.a;
	if (ALPHA <= 0.0 || ALPHA < spine_alpha_cutoff) discard;

	// Keep ordinary depth testing against props and actors. For pixels below the foot
	// plane, test at the ray's intersection with that plane so ground cannot cut them off.
	DEPTH = FRAGCOORD.z;
	vec3 world_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (world_position.y < ground_world_y) {
		bool orthographic = PROJECTION_MATRIX[3][3] > 0.5;
		vec3 ray = orthographic ? -INV_VIEW_MATRIX[2].xyz
			: world_position - INV_VIEW_MATRIX[3].xyz;
		if (abs(ray.y) > 0.00001) {
			vec3 on_ground = world_position
				+ ray * ((ground_world_y - world_position.y) / ray.y);
			// Preserve Spine draw-order separation after flattening the ground depth;
			// otherwise overlapping low slots become coplanar and flicker.
			vec4 ground_view = VIEW_MATRIX * vec4(on_ground, 1.0);
			ground_view.z += layer_depth_meters;
			vec4 clip = PROJECTION_MATRIX * ground_view;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			DEPTH = clip.z / clip.w * 0.5 + 0.5;
#else
			DEPTH = clip.z / clip.w;
#endif
		}
	}
}
