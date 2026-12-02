shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec4 deep_color : source_color = vec4(0.025, 0.055, 0.075, 1.0);
uniform vec4 crest_color : source_color = vec4(0.10, 0.21, 0.24, 1.0);
uniform vec4 glint_color : source_color = vec4(0.45, 0.69, 0.7, 1.0);
uniform float drift_speed = 0.06;
uniform float glint_strength : hint_range(0.0, 1.0) = 0.38;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

float water_noise(vec2 p) {
	float value = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 3; i++) {
		value += noise2(p) * weight;
		p = mat2(vec2(1.8, 0.7), vec2(-0.7, 1.8)) * p + vec2(8.3, 17.1);
		weight *= 0.5;
	}
	return value;
}

void fragment() {
	vec2 flow = vec2(TIME * drift_speed, -TIME * drift_speed * 0.6);
	vec2 p = world_xz * vec2(0.19, 0.28);
	vec2 warp = vec2(water_noise(p + flow), water_noise(p - flow + vec2(7.3)));
	float broad = water_noise(p + warp * 1.3 + flow);
	float detail = water_noise(p * 3.2 - flow + warp);
	// Broken, low-contrast patches avoid the evenly spaced ribbons of the old sea.
	float sheen = smoothstep(0.38, 0.72, broad) * 0.3;
	sheen += smoothstep(0.54, 0.76, detail) * 0.09;
	vec3 water = mix(deep_color.rgb, crest_color.rgb, sheen);

	// Sparse world-anchored reflections brighten and fade instead of blinking.
	vec2 cell = floor(world_xz * 0.75);
	float seed = hash21(cell);
	vec2 centre = vec2(hash21(cell + 3.7), hash21(cell + 12.4)) * 0.6 + 0.2;
	vec2 local = fract(world_xz * 0.75) - centre;
	float radius = length(local * vec2(0.55, 1.8));
	float spot = 1.0 - smoothstep(0.015, 0.07 + fwidth(radius), radius);
	float pulse = pow(max(0.0, sin(TIME * 0.65 + seed * 47.0)), 8.0);
	float glint = spot * pulse * step(0.94, seed) * glint_strength;
	ALBEDO = water + glint_color.rgb * glint;
}
