shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Ground layer of a sea geyser. Warning: an inked ring marks the hit circle while water wells up
// from the centre and boils. Eruption: ripples race outward over a wet, foam-edged patch that
// soaks away.

uniform vec4 water_color : source_color = vec4(0.2, 0.78, 0.82, 1.0);
uniform vec4 foam_color : source_color = vec4(0.94, 1.0, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.03, 0.17, 0.3, 1.0);
uniform vec4 wet_color : source_color = vec4(0.05, 0.2, 0.26, 0.5);
// Hit radius as a share of the quad's half size.
uniform float radius_ratio = 0.77;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float erupted : hint_range(0.0, 1.0) = 0.0;
uniform float ripple : hint_range(0.0, 1.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

float band(float r, float centre, float half_width, float aa) {
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(r - centre));
}

// Round bubbles that swell and pop in their own grid cell.
float bubbles(vec2 p, float density, float speed) {
	vec2 cell = floor(p * density);
	vec2 local = fract(p * density) - 0.5;
	float life = fract(TIME * speed * (0.7 + hash21(cell) * 0.6) + hash21(cell + 4.0));
	local -= (vec2(hash21(cell + 1.0), hash21(cell + 2.0)) - 0.5) * 0.4;
	float size = 0.08 + life * 0.24;
	float ring = band(length(local), size, 0.055, 0.03);
	return ring * step(0.45, hash21(cell + 7.0)) * (1.0 - smoothstep(0.8, 1.0, life));
}

// Layers `colour` at `amount` over what is already drawn.
void paint(inout vec4 under, vec3 colour, float amount) {
	float alpha = clamp(amount, 0.0, 1.0);
	float total = alpha + under.a * (1.0 - alpha);
	under.rgb = (colour * alpha + under.rgb * under.a * (1.0 - alpha)) / max(total, 0.0001);
	under.a = total;
}

void fragment() {
	vec2 centred = (UV - 0.5) * 2.0 / radius_ratio;
	float r = length(centred);
	float angle = atan(centred.y, centred.x);
	float aa = fwidth(r) + 0.003;
	vec4 result = vec4(0.0);

	if (erupted < 0.5) {
		float inside = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
		paint(result, water_color.rgb, inside * (0.12 + progress * 0.1));
		// The pool wells up from the centre and fills the ring when time is up.
		float wave = (noise2(vec2(angle * 4.0, TIME * 3.0)) - 0.5) * 0.09 * (1.0 - progress);
		float edge = progress * (1.0 + wave);
		float pool = 1.0 - smoothstep(edge - aa, edge + aa, r);
		vec3 deep = mix(water_color.rgb, ink_color.rgb, 0.35 * (1.0 - r));
		paint(result, deep, pool * 0.68 * inside);
		paint(result, foam_color.rgb, band(r, edge - 0.035, 0.03, aa) * inside);
		float churn = bubbles(centred + vec2(seed), 5.0, 1.4 + progress * 2.2);
		paint(result, foam_color.rgb, churn * pool);
		// Dark vent mouth that the water forces open.
		float mouth = 0.1 + progress * 0.14 + (noise2(vec2(angle * 5.0, seed)) - 0.5) * 0.08;
		paint(result, ink_color.rgb, (1.0 - smoothstep(mouth - aa, mouth + aa, r)) * 0.85);
		float surge = smoothstep(0.7, 1.0, progress);
		float gush = 1.0 - smoothstep(mouth * 0.75 - aa, mouth * 0.75 + aa, r);
		paint(result, foam_color.rgb, gush * surge * (0.75 + 0.25 * sin(TIME * 40.0)));
		// Ink - bright line - ink, so the hit circle reads on pale sand and dark water alike.
		float pulse = 0.75 + 0.25 * sin(TIME * mix(8.0, 24.0, progress));
		paint(result, ink_color.rgb, band(r, 1.0, 0.075, aa) * 0.9);
		paint(result, mix(water_color.rgb, foam_color.rgb, pulse), band(r, 1.0, 0.038, aa));
	} else {
		float broken = (noise2(centred * 3.2 + vec2(seed)) - 0.5) * 0.42;
		float soaked = 0.35 + wetness * 0.65;
		float patch_edge = 0.98 * soaked + broken;
		float patch_area = 1.0 - smoothstep(patch_edge - aa, patch_edge + aa, r);
		paint(result, wet_color.rgb, patch_area * wet_color.a * wetness);
		float lace = band(r, patch_edge - 0.04, 0.035, aa)
			* step(0.38, noise2(centred * 7.0 + vec2(TIME * 0.8, seed)));
		paint(result, foam_color.rgb, lace * wetness);
		paint(result, foam_color.rgb, bubbles(centred - vec2(seed), 4.0, 1.1) * patch_area * wetness);
		for (int i = 0; i < 2; i++) {
			float age = clamp(ripple * 1.35 - float(i) * 0.35, 0.0, 1.0);
			float ring_r = mix(0.25, 1.28, 1.0 - (1.0 - age) * (1.0 - age));
			float shown = step(0.001, age) * (1.0 - age);
			float thickness = 0.085 * (1.0 - age) + 0.012;
			paint(result, ink_color.rgb, band(r + broken * 0.12, ring_r, thickness + 0.025, aa) * shown);
			paint(result, foam_color.rgb, band(r + broken * 0.12, ring_r, thickness, aa) * shown * 1.4);
		}
	}
	ALBEDO = result.rgb;
	ALPHA = result.a;
}
