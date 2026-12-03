shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 rain_color : source_color = vec4(0.53, 0.65, 0.73, 0.22);

void vertex() {
	// Face the camera without moving the particle's world-space origin.
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * scale.x, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * scale.y, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * scale.z, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float side = 1.0 - smoothstep(0.0, 1.0, abs(UV.x - 0.5) * 2.0);
	float tip = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	ALBEDO = rain_color.rgb;
	ALPHA = rain_color.a * COLOR.a * side * tip;
}
