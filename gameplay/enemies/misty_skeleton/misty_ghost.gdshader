shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_disabled;
// The Misty Skeleton as the ghost it is: pale, see-through and frayed towards the feet. Worn by
// the body while it fades in or out and by the after-images beside it. Decodes the artwork like
// SpineSprite3D's own material.

uniform sampler2D spine_texture : repeat_disable;
uniform bool spine_premultiplied_alpha = false;
uniform bool spine_camera_relative_depth = true;
uniform float spine_alpha_cutoff = 0.001;
// Spine copies these once, when the material is put on. What changes every frame arrives in the
// dark colour instead: red is the hit flash, green how much of a ghost it is, blue how far it
// has faded away.
uniform float least_ghost : hint_range(0.0, 1.0) = 0.0;
uniform float fray_meters = 0.95;
uniform vec3 pale_color : source_color = vec3(0.80, 1.0, 0.93);
uniform vec3 deep_color : source_color = vec3(0.07, 0.42, 0.40);

varying vec4 spine_light_color;
varying vec3 spine_dark_color;
varying float ghost;
varying float height_meters;

vec3 to_linear(vec3 color) {
	return mix(pow((color + vec3(0.055)) / 1.055, vec3(2.4)), color / 12.92,
		lessThanEqual(color, vec3(0.04045)));
}

void vertex() {
	if (spine_camera_relative_depth
		&& dot(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz, MODEL_NORMAL_MATRIX[2]) < 0.0) {
		VERTEX.z = -VERTEX.z;
	}
	spine_light_color = CUSTOM0;
	spine_dark_color = vec3(CUSTOM1.r);
	ghost = max(least_ghost, CUSTOM1.g);
	spine_light_color.a *= 1.0 - CUSTOM1.b;
	height_meters = VERTEX.y;
	// It sways like smoke, most where it has come loose from the ground.
	float loose = 1.0 - smoothstep(0.0, 1.8, height_meters);
	VERTEX.x += sin(height_meters * 5.0 - TIME * 7.0) * (0.02 + 0.07 * loose) * ghost;
	if (!OUTPUT_IS_SRGB) {
		spine_light_color.rgb = to_linear(spine_light_color.rgb);
		spine_dark_color = to_linear(spine_dark_color);
	}
}

void fragment() {
	vec4 tex = texture(spine_texture, UV);
	if (spine_premultiplied_alpha) {
		tex.rgb = tex.a > 0.000001 ? tex.rgb / tex.a : vec3(0.0);
	}
	vec3 shown = tex.rgb;
	if (!OUTPUT_IS_SRGB) tex.rgb = to_linear(tex.rgb);
	vec3 color = tex.rgb * spine_light_color.rgb + (vec3(1.0) - tex.rgb) * spine_dark_color;
	float light = dot(shown, vec3(0.30, 0.59, 0.11));
	color = mix(color, mix(deep_color, pale_color, smoothstep(0.10, 0.75, light)), ghost);
	float fray = smoothstep(0.0, fray_meters, height_meters);
	ALPHA = tex.a * spine_light_color.a * mix(1.0, fray, ghost);
	if (ALPHA <= 0.0 || ALPHA < spine_alpha_cutoff) discard;
	ALBEDO = color;
}
