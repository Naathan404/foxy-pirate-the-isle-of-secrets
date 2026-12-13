shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;

// Cel-shaded attack smears. Mixed rather than added, so they keep their colour over bright sand.
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.82, 1.0);
uniform vec4 tint : source_color = vec4(1.0, 0.68, 0.14, 1.0);
uniform vec4 edge_color : source_color = vec4(0.78, 0.22, 0.04, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
// 0: crescent ribbon, UV.x from tail to blade and UV.y from the outer to the inner edge.
// 1: thrust, UV.y from the hand to the point and UV.x across it.
uniform int shape = 0;

float hash(float value) {
	return fract(sin(value * 91.17 + seed * 17.3) * 4375.85);
}

// How far inside an outline a pixel is, turned into flat bands of colour.
vec4 cel(float inside) {
	float softness = max(fwidth(inside), 0.004);
	vec3 color = mix(edge_color.rgb, tint.rgb, smoothstep(0.16 - softness, 0.16 + softness, inside));
	color = mix(color, core_color.rgb, smoothstep(0.52 - softness, 0.52 + softness, inside));
	return vec4(color, smoothstep(0.0, softness * 2.0, inside));
}

vec4 crescent(vec2 uv, float freshness) {
	float tail = smoothstep(0.0, 0.5, uv.x);
	float inside = min(uv.y * 4.0, (1.0 - uv.y) * 1.35) * tail;
	float streak = hash(floor(uv.y * 9.0));
	inside -= (1.0 - freshness) * (0.45 + streak * 0.7);
	return cel(inside);
}

vec4 thrust(vec2 uv) {
	float across = abs(uv.x * 2.0 - 1.0);
	float along = uv.y;
	// A needle that swells toward the point and closes sharply.
	float swell = pow(along, 1.4) * (1.0 - smoothstep(0.7, 1.0, along)) * 1.05;
	float width = max(0.0001, swell * 0.5 * (1.0 - progress * 0.75));
	float inside = 1.0 - across / width;
	// The tail burns away in separate streaks, chasing the point.
	float lane = hash(floor(uv.x * 22.0));
	float gone = progress * 1.15 - 0.22 + lane * 0.3;
	inside = min(inside, (along - gone) * 5.0);
	vec4 result = cel(inside);
	// Air cut open by the point: two swept fins that slide back and spread.
	for (int index = 0; index < 2; index++) {
		float start = 0.97 - float(index) * 0.2 - progress * 0.16;
		float curve = start - across * across * 0.3 - across * 0.12;
		float span = (1.0 - float(index) * 0.3) * (0.55 + progress * 0.45);
		float thickness = 0.05 * (1.0 - progress) * smoothstep(span, span * 0.35, across);
		float fin = 1.0 - abs(along - curve) / max(thickness, 0.0001);
		vec4 stroke = cel(min(fin, (across - width * 0.8) * 12.0));
		result = mix(result, vec4(stroke.rgb, 1.0), stroke.a * (1.0 - result.a));
	}
	// Loose speed lines beside the needle.
	float row = floor(uv.x * 16.0);
	float line_start = hash(row + 5.0) * 0.45 + progress * 0.5;
	float line = 1.0 - abs(fract(uv.x * 16.0) - 0.5) * 7.0;
	line = min(line, min(along - line_start, line_start + 0.24 - along) * 14.0);
	line *= step(0.62, hash(row + 11.0)) * step(width, across);
	vec4 speed = cel(line);
	return mix(result, vec4(speed.rgb, 1.0), speed.a * (1.0 - result.a) * 0.85);
}

void fragment() {
	vec4 smear = shape == 0 ? crescent(UV, COLOR.a) : thrust(UV);
	ALBEDO = smear.rgb;
	ALPHA = smear.a * (1.0 - smoothstep(0.7, 1.0, progress));
}
