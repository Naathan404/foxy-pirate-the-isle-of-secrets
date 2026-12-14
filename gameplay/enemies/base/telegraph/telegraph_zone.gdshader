shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

// Ground warning of an enemy attack: the soft rim is where the hit lands, the fill says when.
// Every shape stays inside its quad, so it never claims more ground than the hit covers.
uniform vec3 fill_color : source_color = vec3(1.0, 0.22, 0.08);
uniform vec3 rim_color : source_color = vec3(1.0, 0.62, 0.32);
uniform vec3 shade_color : source_color = vec3(0.45, 0.07, 0.03);
uniform vec3 flash_color : source_color = vec3(1.0, 0.85, 0.45);

instance uniform float progress = 0.0;
instance uniform float flash = 0.0;
// 0 lane, 1 circle, 2 claw swipe.
instance uniform float shape = 1.0;
instance uniform vec2 size_meters = vec2(2.0, 2.0);

const float SHADE_METERS = 0.05;
const float RIM_METERS = 0.11;
const float GLOW_METERS = 0.45;
const float FRONT_METERS = 0.16;
// A lane starts narrower and fainter than it ends.
const float LANE_TAIL_WIDTH = 0.65;
const float ARROW_SPACING_METERS = 0.8;
const float ARROWS_PER_SECOND = 1.8;

float band(float value, float center, float half_width) {
	return 1.0 - smoothstep(half_width * 0.4, half_width, abs(value - center));
}

void fragment() {
	vec2 half_size = size_meters * 0.5;
	vec2 point = (UV - vec2(0.5)) * size_meters;
	// Metres from the edge, positive inside.
	float inside;
	float reach = UV.x;
	float span = size_meters.x;
	float mark = 0.0;
	float fade = 1.0;
	if (shape > 1.5) {
		// A rounded blot with two claw streaks curving away from the attacker.
		vec2 unit = abs(point / half_size);
		float radius = pow(pow(unit.x, 3.0) + pow(unit.y, 3.0), 1.0 / 3.0);
		inside = (1.0 - radius) * min(half_size.x, half_size.y);
		float arc = length(point - vec2(-size_meters.x * 0.3, 0.0));
		float taper = max(0.0, 1.0 - unit.y * unit.y * 1.4);
		mark = 1.6 * band(arc, size_meters.x * 0.45, 0.2 * taper)
				+ 1.4 * band(arc, size_meters.x * 0.68, 0.15 * taper);
		mark *= step(0.01, taper);
	} else if (shape > 0.5) {
		// A circle with a brushed, slightly uneven edge.
		float angle = atan(point.y, point.x);
		float wobble = 0.03 + 0.018 * sin(angle * 7.0) + 0.012 * sin(angle * 13.0 + 1.7);
		reach = length(point) / half_size.x;
		span = half_size.x;
		inside = half_size.x * (1.0 - wobble) - length(point);
	} else {
		// A capsule that widens forwards, with arrows running towards the hit.
		float width = half_size.y * mix(LANE_TAIL_WIDTH, 1.0, UV.x);
		float along = max(abs(point.x) - (half_size.x - width), 0.0);
		inside = width - length(vec2(along, point.y));
		float phase = fract(
				(point.x + abs(point.y) * 0.9) / ARROW_SPACING_METERS - TIME * ARROWS_PER_SECOND);
		mark = smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.18, 0.28, phase));
		mark *= 1.0 - smoothstep(width * 0.45, width * 0.65, abs(point.y));
		fade = mix(0.35, 1.0, smoothstep(0.0, 0.45, UV.x));
	}
	if (inside < 0.0) {
		discard;
	}
	float soft = max(fwidth(inside), 0.01);
	float edge_glow = 1.0 - smoothstep(0.0, GLOW_METERS, inside);
	float filled = 1.0 - smoothstep(progress - 0.04, progress + 0.04, reach);
	float front = 1.0 - smoothstep(0.0, FRONT_METERS, abs(reach - progress) * span);
	vec3 color = mix(fill_color, rim_color, front * 0.6);
	float alpha = 0.05 + edge_glow * 0.28 + filled * 0.26 + front * 0.22;
	float streak = clamp(mark, 0.0, 1.0) * (0.45 + 0.55 * filled);
	color = mix(color, rim_color, streak);
	alpha += streak * 0.4;
	// The rim is brighter than the fill, over a thin shade that separates it from pale sand.
	float rim = 1.0 - smoothstep(RIM_METERS - soft, RIM_METERS + soft, inside);
	color = mix(color, rim_color, rim);
	alpha = mix(alpha, 0.92, rim);
	float shade = 1.0 - smoothstep(SHADE_METERS - soft, SHADE_METERS + soft, inside);
	color = mix(color, shade_color, shade);
	alpha = mix(alpha, 0.45, shade);
	float lit = flash * (1.0 - shade);
	ALBEDO = mix(color, flash_color, lit * 0.65);
	ALPHA = clamp((alpha + lit * 0.2) * fade * smoothstep(0.0, soft, inside), 0.0, 1.0);
}
