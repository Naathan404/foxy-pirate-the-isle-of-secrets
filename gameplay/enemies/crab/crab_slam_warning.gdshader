shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 tint : source_color = vec4(1.0, 0.12, 0.18, 0.95);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

// The fixed outer edge is the damage boundary; only the inner countdown moves.
const float RIM_RADIUS = 0.92;
const float RIM_WIDTH = 0.045;
const float INNER_WIDTH = 0.014;
const float NOTCH_COUNT = 12.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float aa = max(fwidth(radius), 0.002);
	float inside = 1.0 - smoothstep(RIM_RADIUS - aa, RIM_RADIUS, radius);
	float rim = smoothstep(RIM_RADIUS - RIM_WIDTH - aa,
		RIM_RADIUS - RIM_WIDTH + aa, radius) * inside;
	float urgency = smoothstep(0.0, 1.0, progress);
	float grain = fract(sin(dot(floor(p * 90.0), vec2(127.1, 311.7))) * 43758.5453);
	float wash = (0.11 + urgency * 0.14) * (0.85 + grain * 0.15) * inside;

	float countdown_radius = mix(0.78, 0.06, urgency);
	float countdown = (1.0 - smoothstep(INNER_WIDTH, INNER_WIDTH + aa,
		abs(radius - countdown_radius))) * inside;
	float notch_angle = abs(sin(angle * NOTCH_COUNT * 0.5));
	float notches = (1.0 - smoothstep(0.04, 0.09, notch_angle))
		* smoothstep(0.74, 0.78, radius) * inside;
	float sweep = 0.5 + 0.5 * cos(angle - progress * 6.283185);
	float pulse = 0.84 + 0.16 * sin(progress * 12.56637);
	float lines = rim * (0.78 + sweep * 0.22) + countdown * 0.65 + notches * 0.4;
	float strength = clamp(wash + lines * pulse, 0.0, 1.0);
	vec3 highlight = vec3(1.0, 0.48, 0.4);
	ALBEDO = mix(tint.rgb, highlight, rim * urgency * 0.38);
	EMISSION = tint.rgb * lines * (0.25 + urgency * 0.35);
	ALPHA = strength * tint.a;
}
