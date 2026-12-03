shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 tint : source_color = vec4(0.76, 0.38, 1.0, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[0].xyz *= length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX[1].xyz *= length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float halo = exp(-dot(p, p) * 4.5) * 0.24;
	float core = pow(max(0.0, 1.0 - abs(p.x) - abs(p.y)), 2.5);
	float edge = 1.0 - smoothstep(0.65, 1.0, length(p));
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.83, 0.49), core * 0.8);
	ALPHA = (halo + core * 0.8) * edge * COLOR.a * tint.a;
}
