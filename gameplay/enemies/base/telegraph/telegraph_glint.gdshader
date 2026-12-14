shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// The four point sparkle shown just before an enemy strikes.
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 point = (UV - vec2(0.5)) * 2.3;
	float star = sqrt(abs(point.x)) + sqrt(abs(point.y));
	float shape = 1.0 - smoothstep(1.1, 1.16, star);
	float body = 1.0 - smoothstep(0.94, 1.0, star);
	float core = 1.0 - smoothstep(0.55, 0.8, star);
	vec3 color = mix(vec3(0.45, 0.04, 0.02), vec3(1.0, 0.72, 0.18), body);
	ALBEDO = mix(color, vec3(1.0), core);
	ALPHA = shape;
}
