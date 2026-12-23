// Seraphina's last moments. Her torso, her skin and its outline fade and fall apart together.

// Both run from the neck (0) to the tip of the tail (1).
uniform float pale : hint_range(0.0, 1.0) = 0.0;
uniform float crumble : hint_range(0.0, 1.0) = 0.0;
uniform vec4 pale_color : source_color = vec4(0.66, 0.72, 0.64, 1.0);
uniform vec4 crumble_glow : source_color = vec4(0.80, 1.0, 0.78, 1.0);

const float PALE_SOFTNESS = 0.18;
const float PALE_STRENGTH = 0.85;
const float CRUMBLE_EDGE = 0.14;

float crumble_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float crumble_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(crumble_hash(cell), crumble_hash(cell + vec2(1.0, 0.0)), f.x),
		mix(crumble_hash(cell + vec2(0.0, 1.0)), crumble_hash(cell + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

// Above zero, this spot has already fallen away.
float crumble_burn(vec2 uv, float progress) {
	if (crumble <= 0.0) {
		return -1.0;
	}
	float tatter = crumble_noise(vec2(uv.x * 7.0, uv.y * 1.6)) * 0.65
		+ crumble_noise(vec2(uv.x * 19.0, uv.y * 5.0)) * 0.35;
	return crumble * 1.7 - progress * 0.55 - tatter * 0.95;
}

vec3 crumble_tint(vec3 color, float progress, float burn) {
	float share = PALE_STRENGTH
		* smoothstep(0.0, PALE_SOFTNESS, pale * (1.0 + PALE_SOFTNESS) - progress);
	float gray = dot(color, vec3(0.30, 0.55, 0.15));
	vec3 faded = mix(color, pale_color.rgb * (0.16 + gray * 1.15), share);
	return mix(faded, crumble_glow.rgb, smoothstep(-CRUMBLE_EDGE, 0.0, burn));
}
