shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// The scorched band under one arm of the Thunder Spiral, drawn on a flat quad that runs from the
// anchor (UV.x = 0) outwards. While warning it is a faint lane with chevrons showing which way it
// will turn; live, a dark inked lane with a jagged white core. Its bright edges are the hitbox.

uniform vec4 glow_color : source_color = vec4(0.62, 0.22, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.97, 0.92, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.09, 0.01, 0.16, 1.0);
// Hit half width as a share of the quad's half width.
uniform float hit_ratio = 0.6;
uniform float length_meters = 11.0;
// 0 while warning, 1 while the arm hurts.
uniform float power : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
// +1 or -1: the side of the lane it is turning towards.
uniform float turn = 1.0;
uniform float seed = 0.0;

float hash11(float p) {
	return fract(sin(p * 127.1 + seed * 3.7) * 43758.5453);
}

float noise1(float x) {
	float cell = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash11(cell), hash11(cell + 1.0), f);
}

// One jagged strand running along the lane, as a distance across it.
float strand(float along, float across, float offset, float reach) {
	float step_time = floor(TIME * 16.0) + offset;
	float jag = (noise1(along * 1.7 + step_time * 2.3) - 0.5) * 1.5
			+ (noise1(along * 5.5 + step_time * 5.1) - 0.5) * 0.55;
	return abs(across - jag * reach);
}

void fragment() {
	float along = UV.x * length_meters;
	float across = (UV.y - 0.5) * 2.0;
	float side = abs(across);
	float aa = fwidth(across) * 1.5;
	float ends = smoothstep(0.0, 0.9, along) * (1.0 - smoothstep(length_meters - 2.0, length_meters, along));

	float lane = 1.0 - smoothstep(hit_ratio - aa, hit_ratio + aa, side);
	float rim = 1.0 - smoothstep(0.02, 0.02 + aa, abs(side - hit_ratio));

	// Warning: a faint lane, with chevrons drifting towards the side the arm will sweep.
	float drift = fract(across * turn * 1.6 - abs(fract(along * 0.55) - 0.5) - TIME * 1.8);
	float chevron = smoothstep(0.6, 0.72, drift) * lane;
	float warning_alpha = max(lane * 0.2 + chevron * 0.3, rim * 0.5);
	vec3 warning = mix(glow_color.rgb, core_color.rgb, chevron * 0.5);

	// Live: a thick white trunk with two forks whipping inside a dark-rimmed violet body.
	float trunk = strand(along, across, 0.0, hit_ratio * 0.35);
	float fork = min(
			strand(along, across, 17.0, hit_ratio * 0.85), strand(along, across, 41.0, hit_ratio));
	float surge = 0.8 + 0.2 * noise1(along * 0.9 - TIME * 14.0);
	float core = 1.0 - smoothstep(0.1 * surge, 0.1 * surge + 0.08 + aa, trunk);
	core = max(core, 1.0 - smoothstep(0.025, 0.05 + aa, fork));
	float shine = clamp(exp(-trunk * 4.0) + exp(-fork * 11.0) * 0.6, 0.0, 1.0) * surge;
	float ink = (1.0 - smoothstep(0.06, 0.06 + aa, abs(side - hit_ratio - 0.04))) * 0.85;
	float halo = exp(-max(side - hit_ratio, 0.0) * 6.0) * (1.0 - lane);

	vec3 live = mix(ink_color.rgb, glow_color.rgb, clamp(shine + halo, 0.0, 1.0));
	live = mix(live, ink_color.rgb, ink);
	live = mix(live, core_color.rgb, clamp(core + shine * shine * 0.45, 0.0, 1.0));
	float live_alpha = max(max(lane * 0.78, ink), max(halo * 0.6, core));

	ALBEDO = mix(warning, live, power);
	ALPHA = mix(warning_alpha, live_alpha, power) * ends * fade;
}
