shader_type canvas_item;
render_mode unshaded, blend_add;

// Streaks rushing in from the screen edges while Foxy dashes. The middle stays clear.

uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.45, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7778;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float radius = length(p);
	float turn = (atan(p.y, p.x) + PI) / TAU * 150.0;
	float lane = floor(turn);
	float frame = floor(TIME * 30.0);
	float picked = step(0.74, hash(lane + frame * 17.0));
	float thin = 1.0 - smoothstep(0.1, 0.5, abs(fract(turn) - 0.5));
	float start = 0.42 + 0.3 * hash(lane * 3.0 + frame);
	float reach = smoothstep(start, start + 0.35, radius);
	COLOR = vec4(tint.rgb, picked * thin * reach * intensity * tint.a);
}
