shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;

// The papery copy of the body that Seraphina slips out of.
uniform vec4 skin_color : source_color = vec4(0.62, 0.78, 0.58, 1.0);
uniform vec4 crease_color : source_color = vec4(0.20, 0.34, 0.22, 1.0);
uniform vec4 glow_color : source_color = vec4(0.55, 1.0, 0.48, 1.0);
// The copy peels off from the head (0) to the tail (1).
uniform float peel : hint_range(0.0, 1.1) = 1.1;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float body_alpha : hint_range(0.0, 1.0) = 0.42;
uniform float flutter_meters : hint_range(0.0, 0.3) = 0.05;
// Sacs of venom: where on the body (0 head, 1 tail), how ripe, and 1 once torn open.
const int MAX_SACS = 4;
const float SAC_HALF_LENGTH = 0.021;
uniform vec4 sacs[MAX_SACS];
uniform float sac_height_meters = 0.30;

varying float sac_glow;
varying float sac_hole;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	// Loose skin flutters, and collapses as it falls apart.
	float wave = sin(UV.y * 2.6 + TIME * 9.0) * flutter_meters;
	float swell = 0.0;
	sac_glow = 0.0;
	sac_hole = 0.0;
	for (int i = 0; i < MAX_SACS; i++) {
		float away = (UV2.x - sacs[i].x) / SAC_HALF_LENGTH;
		float near = exp(-away * away);
		// The riper the sac, the faster it throbs.
		float throb = 0.5 + 0.5 * sin(TIME * mix(6.0, 26.0, sacs[i].y));
		float ripe = sacs[i].y * (1.0 - sacs[i].z);
		swell += near * ripe * (0.85 + 0.15 * throb);
		sac_glow = max(sac_glow, near * ripe * (0.65 + 0.35 * throb));
		sac_hole = max(sac_hole, near * sacs[i].z);
	}
	VERTEX += NORMAL * (wave - dissolve * 0.30 + swell * sac_height_meters);
}

void fragment() {
	float tatter = noise(vec2(UV.x * 7.0, UV.y * 1.6)) * 0.65 + noise(vec2(UV.x * 19.0, UV.y * 5.0)) * 0.35;
	float peel_gap = peel - UV2.x - (tatter - 0.5) * 0.05;
	// Burst from the torn neck towards the tail.
	float burn = dissolve * 1.7 - UV2.x * 0.55 - tatter * 0.95;
	if (peel_gap < 0.0 || burn > 0.0 || sac_hole > 0.45 + tatter * 0.35) {
		discard;
	}
	float row = floor(UV.y * 3.5);
	vec2 cell = fract(vec2(UV.x * 12.0 + mod(row, 2.0) * 0.5, UV.y * 3.5));
	vec2 centered = abs(cell - vec2(0.5));
	float crease = smoothstep(0.38, 0.49, centered.x * 1.05 + centered.y * 0.65);
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = 1.0 - smoothstep(0.12, 0.42, facing);
	float edge = max(1.0 - smoothstep(0.0, 0.05, peel_gap), smoothstep(-0.16, 0.0, burn) * step(0.001, dissolve));
	vec3 color = mix(skin_color.rgb, crease_color.rgb, max(crease * 0.75, rim * 0.85));
	color = mix(color, glow_color.rgb, clamp(edge * 0.5 + sac_glow * 0.9, 0.0, 1.0));
	ALBEDO = color;
	ALPHA = clamp(body_alpha + crease * 0.30 + rim * 0.55 + edge + sac_glow * 0.6, 0.0, 1.0);
}
