shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// One quad paints the ground rune ring or the upright light pillar of a finished repair.
// All motion comes from `progress` (0 = burst starts, 1 = faded out), set per instance so the
// ring and pillar share a single shader program and the CPU only writes one float each.
uniform vec3 glow_color : source_color = vec3(1.0, 0.78, 0.32);
uniform float intensity = 1.6;
uniform bool upright = false;
instance uniform float progress : hint_range(0.0, 1.0) = 1.0;

const float TAU_RADIANS = 6.2831853;
const float RING_BAND_WIDTH = 0.06;
const float RING_TRAIL_LENGTH = 0.35;
const float RING_TRAIL_STRENGTH = 0.35;
const float RUNE_COUNT = 24.0;
const float RUNE_RADIUS_RATIO = 0.8;
const float RUNE_BAND_WIDTH = 0.03;
const float RUNE_FILL = 0.55;
const float RUNE_STRENGTH = 0.6;
const float RUNE_SPIN_TURNS = 0.5;
const float RING_FADE_POWER = 1.5;
const float PILLAR_RISE_END = 0.35;
const float PILLAR_ATTACK_END = 0.1;
const float PILLAR_EDGE_SOFTNESS = 0.15;
const float PILLAR_WIDTH_FALLOFF = 2.0;
const float PILLAR_HEIGHT_FALLOFF = 1.6;
const float PILLAR_FADE_POWER = 2.0;

void vertex() {
	if (upright) {
		// Turn around the vertical axis only, so the pillar always faces the camera.
		MODELVIEW_MATRIX = VIEW_MATRIX
			* mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

float ring_glow(vec2 centered) {
	float radius = length(centered) * 2.0;
	float front = 1.0 - pow(1.0 - progress, 3.0);
	float band = exp(-pow((radius - front) / RING_BAND_WIDTH, 2.0));
	float trail = smoothstep(front - RING_TRAIL_LENGTH, front, radius)
		* step(radius, front) * RING_TRAIL_STRENGTH;
	float turn = atan(centered.y, centered.x) / TAU_RADIANS + progress * RUNE_SPIN_TURNS;
	float tick = smoothstep(RUNE_FILL, RUNE_FILL + 0.05, fract(turn * RUNE_COUNT));
	float rune_band = exp(-pow((radius - front * RUNE_RADIUS_RATIO) / RUNE_BAND_WIDTH, 2.0));
	return (band + trail + tick * rune_band * RUNE_STRENGTH) * pow(1.0 - progress, RING_FADE_POWER);
}

float pillar_glow(vec2 uv) {
	float height = 1.0 - uv.y;
	float reach = smoothstep(0.0, PILLAR_RISE_END, progress);
	float extent = smoothstep(reach, reach - PILLAR_EDGE_SOFTNESS, height);
	float column = pow(1.0 - smoothstep(0.0, 0.5, abs(uv.x - 0.5)), PILLAR_WIDTH_FALLOFF);
	float taper = pow(1.0 - height, PILLAR_HEIGHT_FALLOFF);
	float attack = smoothstep(0.0, PILLAR_ATTACK_END, progress);
	return column * taper * extent * attack * pow(1.0 - progress, PILLAR_FADE_POWER);
}

void fragment() {
	float glow = upright ? pillar_glow(UV) : ring_glow(UV - vec2(0.5));
	ALBEDO = glow_color * intensity;
	ALPHA = clamp(glow, 0.0, 1.0);
}
