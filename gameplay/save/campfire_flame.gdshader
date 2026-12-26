shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D flame_texture : source_color, filter_linear, repeat_disable;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
// Shared with the light, the halo and the ground glow, so they all jump together. 1 = steady.
uniform float flicker = 1.0;
uniform float height_meters = 1.5;
uniform float sway_strength = 0.045;
uniform float lick_strength = 0.028;
// Values above 1 are picked up by the room's glow.
uniform float body_brightness = 1.15;
uniform float core_brightness = 1.9;

void vertex() {
	// Grow from the logs, keeping the base planted while the tips leap.
	float height_weight = 1.0 - UV.y;
	float leap = 1.0 + (flicker - 1.0) * 0.55 + sin(TIME * 6.7) * 0.03;
	VERTEX.y = (VERTEX.y + height_meters * 0.5) * max(0.02, intensity) * leap
		- height_meters * 0.5;
	VERTEX.x += (sin(TIME * 3.1 - height_weight * 3.0) + 0.5 * sin(TIME * 7.9 - height_weight * 5.0))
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
	// Two waves climbing at different speeds bend the painted tongues without a visible loop.
	uv.x += (sin(height_weight * 9.0 - TIME * 6.1) + 0.6 * sin(height_weight * 17.0 - TIME * 9.7))
		* height_weight * lick_strength;
	uv.y += sin(UV.x * 11.0 + TIME * 5.3) * height_weight * lick_strength;
	vec4 flame = texture(flame_texture, uv);
	// Green separates the yellow and cream heart from the orange tongues and the dark outline.
	float heart = smoothstep(0.35, 0.85, flame.g);
	ALBEDO = flame.rgb * mix(body_brightness, core_brightness, heart) * flicker;
	ALPHA = flame.a * smoothstep(0.0, 0.16, intensity);
}
