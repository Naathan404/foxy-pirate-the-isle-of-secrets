shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The circle on the ground under the star: its warning, its glow while Foxy cuts through it
// and the wave that bursts out of it. UV 0..1 covers `margin` times the damage radius.

uniform vec4 glow_color : source_color = vec4(1.0, 0.62, 0.08, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.95, 0.68, 1.0);
uniform float margin = 1.35;
// Fills from the centre while charging.
uniform float charge : hint_range(0.0, 1.0) = 0.0;
// 0..1 once while the burst rolls out.
uniform float burst : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * margin;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float rim = exp(-pow((r - 1.0) * 38.0, 2.0));
	float inner_rim = exp(-pow((r - 0.9) * 60.0, 2.0)) * 0.55;
	float ticks = step(0.6, fract((angle + TIME * 1.4) / TAU * 36.0))
			* smoothstep(0.905, 0.925, r) * (1.0 - smoothstep(0.965, 0.985, r));
	float disc = (1.0 - smoothstep(0.98, 1.0, r)) * (0.1 + 0.12 * r * r);
	float filled = (1.0 - smoothstep(charge - 0.03, charge, r)) * 0.14;
	float front = exp(-pow((r - charge) * 26.0, 2.0)) * step(0.001, charge) * step(charge, 0.999);
	// Two counter-turning rune bands inside give the circle depth.
	float runes = step(0.45, fract((angle - TIME * 0.9) / TAU * 14.0))
			* step(0.35, hash(vec2(floor((angle - TIME * 0.9) / TAU * 56.0), 7.0)))
			* smoothstep(0.585, 0.6, r) * (1.0 - smoothstep(0.66, 0.675, r));
	float rune_rims = exp(-pow((r - 0.56) * 90.0, 2.0)) + exp(-pow((r - 0.7) * 90.0, 2.0));
	float shape = max(rim, inner_rim + ticks * 0.7);
	shape = max(shape, (runes * 0.5 + rune_rims * 0.3) * smoothstep(0.1, 0.6, charge));
	float alpha = max(shape, disc + filled + front * 0.8);

	float heat = rim;
	if (burst > 0.0) {
		float wave_radius = mix(0.15, margin * 0.98, 1.0 - pow(1.0 - burst, 3.0));
		float wave = exp(-pow((r - wave_radius) * 15.0, 2.0)) * (1.0 - burst);
		float flash = (1.0 - smoothstep(0.7, 1.05, r)) * pow(1.0 - burst, 3.0) * 0.38;
		float spoke_noise = hash(vec2(floor((angle + PI) / TAU * 44.0), 3.0));
		float cracks = step(0.72, spoke_noise)
				* (1.0 - smoothstep(wave_radius - 0.35, wave_radius, r))
				* smoothstep(0.15, 0.4, r) * (1.0 - burst);
		alpha = max(alpha, max(wave * 1.4, max(flash, cracks * 0.7)));
		heat = max(heat, wave + flash);
	}

	ALBEDO = mix(glow_color.rgb, core_color.rgb, clamp(heat, 0.0, 1.0)) * 1.5;
	ALPHA = clamp(alpha, 0.0, 1.0) * opacity;
}
