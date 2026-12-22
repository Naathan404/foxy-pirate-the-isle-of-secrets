shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A ragged hole with a rim of turned-up earth on a flat square.
uniform vec4 pit_color : source_color = vec4(0.015, 0.02, 0.018, 1.0);
uniform vec4 rim_dark : source_color = vec4(0.09, 0.08, 0.05, 1.0);
uniform vec4 rim_light : source_color = vec4(0.30, 0.28, 0.18, 1.0);
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform float pixels = 56.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.0) * 43758.5453);
}

float ring_noise(float turn, float count) {
	float x = turn * count;
	float a = hash(vec2(mod(floor(x), count), count));
	float b = hash(vec2(mod(floor(x) + 1.0, count), count));
	return mix(a, b, smoothstep(0.0, 1.0, fract(x)));
}

void fragment() {
	if (open < 0.02) {
		discard;
	}
	vec2 p = (floor(UV * pixels) + 0.5) / pixels * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x) / TAU + 0.5;
	float ragged = ring_noise(turn, 11.0) * 0.6 + ring_noise(turn, 23.0) * 0.4;
	float pit = (0.44 + 0.08 * ragged) * open;
	float rim = (0.62 + 0.26 * ragged) * open;
	if (r > rim) {
		discard;
	}
	float clod = hash(floor(UV * pixels * 0.5));
	// Light falls from the upper left, like on the props of the swamp.
	float lit = clamp(0.5 - dot(p / max(r, 0.001), vec2(0.6, 0.8)) * 0.4 + (clod - 0.5) * 0.7, 0.0, 1.0);
	vec3 earth = mix(rim_dark.rgb, rim_light.rgb, floor(lit * 4.0) / 4.0);
	float inside = step(r, pit);
	ALBEDO = mix(earth, pit_color.rgb, inside);
	ALPHA = mix(1.0 - smoothstep(rim * 0.86, rim, r) * 0.75, 1.0, inside);
}
