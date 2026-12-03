shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D flame_texture : source_color, filter_linear, repeat_disable;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float height_meters = 1.5;
uniform float sway_strength = 0.035;

void vertex() {
	// Grow from the logs, keeping the base planted while the tips breathe.
	float height_weight = 1.0 - UV.y;
	float breath = 1.0 + sin(TIME * 4.2) * 0.035 + sin(TIME * 6.7) * 0.015;
	VERTEX.y = (VERTEX.y + height_meters * 0.5) * max(0.02, intensity) * breath
		- height_meters * 0.5;
	VERTEX.x += sin(TIME * 3.1 - height_weight * 3.0)
		* height_weight * height_weight * sway_strength;
	vec3 dimensions = vec3(length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = mat4(vec4(dimensions.x, 0.0, 0.0, 0.0),
		vec4(0.0, dimensions.y, 0.0, 0.0), vec4(0.0, 0.0, dimensions.z, 0.0),
		VIEW_MATRIX * MODEL_MATRIX[3]);
}

void fragment() {
	vec2 uv = UV;
	float height_weight = 1.0 - uv.y;
	uv.x += sin(height_weight * 8.0 - TIME * 4.3) * height_weight * sway_strength;
	vec4 flame = texture(flame_texture, uv);
	ALBEDO = flame.rgb;
	EMISSION = flame.rgb * intensity * 0.12;
	ALPHA = flame.a * smoothstep(0.0, 0.16, intensity);
}
