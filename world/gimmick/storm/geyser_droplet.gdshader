shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Camera-facing particle of a sea geyser. With ink it is a cel bead with a highlight; with
// `softness` raised and no ink it becomes a puff of spray.

uniform vec4 body_color : source_color = vec4(0.24, 0.66, 0.84, 1.0);
uniform vec4 foam_color : source_color = vec4(0.94, 1.0, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.03, 0.17, 0.3, 1.0);
uniform float ink_width : hint_range(0.0, 0.5) = 0.24;
uniform float softness : hint_range(0.01, 1.0) = 0.06;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float shape = 1.0 - smoothstep(1.0 - softness, 1.0, r);
	float fill = 1.0 - smoothstep(1.0 - ink_width - 0.06, 1.0 - ink_width, r);
	float shine = 1.0 - smoothstep(0.24, 0.34, length(p - vec2(-0.2, -0.22)));
	vec3 colour = mix(body_color.rgb, foam_color.rgb, shine);
	if (ink_width > 0.0) {
		colour = mix(ink_color.rgb, colour, fill);
	}
	ALBEDO = colour * COLOR.rgb;
	ALPHA = shape * COLOR.a;
}
