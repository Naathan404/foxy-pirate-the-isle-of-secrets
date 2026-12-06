shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float energy : hint_range(0.0, 1.0) = 0.0;
uniform vec4 waterlight : source_color = vec4(0.25, 0.95, 0.82, 1.0);
uniform vec4 light_core : source_color = vec4(0.91, 1.0, 0.87, 1.0);

void vertex() {
	// Face the camera across the deck and keep the column upright.
	vec3 toward_camera = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	toward_camera.y = 0.0;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), toward_camera));
	vec3 forward = normalize(toward_camera);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(right, 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(forward, 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 point = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float beam = exp(-point.x * point.x * 20.0) * pow(1.0 - point.y, 1.5);
	float core = exp(-point.x * point.x * 150.0) * pow(1.0 - point.y, 0.9);
	float phase = point.y * 14.0 - TIME * 9.0;
	float width = mix(0.14, 0.54, energy) * (1.0 - point.y * 0.48);
	float strands = abs(abs(point.x) - abs(sin(phase)) * width);
	float ribbons = exp(-strands * strands * 460.0) * (1.0 - point.y);
	float glow = (beam * 0.48 + core * 0.46 + ribbons * 0.48)
		* smoothstep(0.3, 1.0, energy);
	ALBEDO = mix(waterlight.rgb, light_core.rgb, core);
	ALPHA = clamp(glow, 0.0, 1.0) * smoothstep(0.0, 0.08, point.y);
}
