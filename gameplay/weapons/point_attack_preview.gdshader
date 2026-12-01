shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.76, 0.57, 1.0, 1.0);
uniform vec4 accent_tint : source_color = vec4(1.0, 0.77, 0.48, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.0;
uniform float inner_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float time_seconds = 0.0;
uniform bool range_only = false;

const float EDGE_RADIUS = 0.94;
const float ORNAMENT_RADIUS = 0.82;
const float RUNE_COUNT = 8.0;
const float ORBIT_SPEED = 0.28;
const float BREATH_SPEED = 2.4;
const float TAU_VALUE = 6.28318530718;

float ring_line(float radius, float center, float width, float aa) {
	return 1.0 - smoothstep(width, width + aa, abs(radius - center));
}

void fragment() {
	vec2 point = (UV - 0.5) * 2.0;
	float radius = length(point);
	float angle = atan(point.y, point.x);
	float aa = max(fwidth(radius), 0.001);
	float breath = 0.88 + 0.12 * sin(time_seconds * BREATH_SPEED);
	float rim = ring_line(radius, EDGE_RADIUS, 0.003, aa);
	float halo = exp(-pow((radius - EDGE_RADIUS) / 0.026, 2.0));
	float orbit_angle = angle - time_seconds * ORBIT_SPEED;
	float arcs = smoothstep(0.25, 0.55, cos(orbit_angle * 3.0));
	float track = ring_line(radius, 0.885, 0.002, aa) * arcs;

	// Polar diamonds orbit inside the boundary; the gameplay edge never moves.
	float sector = TAU_VALUE / RUNE_COUNT;
	float rune_angle = mod(orbit_angle + sector * 0.5, sector) - sector * 0.5;
	float diamond = abs(rune_angle * ORNAMENT_RADIUS) / 0.014;
	diamond += abs(radius - ORNAMENT_RADIUS) / 0.025;
	float runes = 1.0 - smoothstep(0.65, 1.15, diamond);
	float rune_glow = exp(-diamond * 1.5);
	float orbit_glint = pow(max(0.0, cos(angle - time_seconds * 0.85)), 30.0);
	float shimmer = halo * orbit_glint;
	float edge_weight = range_only ? 0.58 : 0.85;
	float ornaments = range_only ? 0.35 : 0.8;
	float ink = exp(-pow((radius - EDGE_RADIUS) / 0.016, 2.0)) * 0.18;

	float glow = halo * 0.28 * breath + shimmer * 0.4 + rune_glow * ornaments;
	float lines = rim * edge_weight + track * ornaments * 0.5 + runes * ornaments;
	float fill = 0.0;
	float inner = 0.0;
	if (!range_only) {
		float mist = 0.65 + 0.35 * sin(angle * 5.0 - time_seconds + radius * 12.0);
		fill = (1.0 - smoothstep(0.1, EDGE_RADIUS, radius)) * 0.055 * mist * breath;
		// Rain shows the blast radius separately from its wider scatter envelope.
		if (inner_ratio < 0.99) {
			inner = ring_line(radius, inner_ratio * EDGE_RADIUS, 0.003, aa) * 0.65;
		}
	}
	float intensity = lines + glow + fill + inner;
	vec3 pearl = mix(tint.rgb, vec3(1.0, 0.94, 0.88), 0.6);
	vec3 color = mix(tint.rgb, accent_tint.rgb, clamp(runes + shimmer, 0.0, 0.75));
	color = mix(color, pearl, clamp(rim * 0.7 + inner, 0.0, 0.8));
	// A restrained dark underlay keeps the fine edge readable on pale sand.
	color = mix(vec3(0.10, 0.055, 0.14), color, clamp(intensity * 3.0, 0.0, 1.0));
	ALBEDO = color;
	EMISSION = color * (0.25 + shimmer * 0.5);
	ALPHA = clamp(intensity + ink, 0.0, 0.95) * opacity * tint.a;
}
