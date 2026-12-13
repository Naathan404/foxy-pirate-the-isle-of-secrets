shader_type canvas_item;
render_mode unshaded;

// Manga-style speed lines rushing in from the screen edges; the middle stays clear so the
// action is never covered. Draws only its own marks and reads no screen texture.

uniform vec4 line_color : source_color = vec4(1.0, 0.97, 0.88, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
// Real-time seconds from the script, so the flicker keeps its rhythm during slow motion.
uniform float phase = 0.0;
uniform float aspect = 1.7778;

const float LANES = 120.0;
const float FLICKER_PER_SECOND = 24.0;
const float LINE_CHANCE = 0.3;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float radius = length(centered);
	float turn = (atan(centered.y, centered.x) + PI) / TAU * LANES;
	float lane = floor(turn);
	float tick = floor(phase * FLICKER_PER_SECOND);

	float picked = step(1.0 - LINE_CHANCE, hash(lane + tick * 17.0));
	float thin = 1.0 - smoothstep(0.08, 0.5, abs(fract(turn) - 0.5));
	float start = 0.34 + 0.3 * hash(lane * 3.0 + tick);
	float reach = smoothstep(start, start + 0.3, radius);
	COLOR = vec4(line_color.rgb, picked * thin * reach * amount * line_color.a);
}
