shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

instance uniform float phase = 0.0;

void fragment() {
	// Put the head at the projectile position and leave room for the curling tail.
	vec2 p = (UV - vec2(0.69, 0.5)) * vec2(2.5, 1.4);
	float tail = max(0.0, -p.x);
	float sway = sin(tail * 5.6 - phase * 22.0);
	float center = sway * tail * 0.085;
	float taper = 1.0 - smoothstep(0.05, 1.48, tail);
	float nose = sqrt(max(0.0, 1.0 - pow(max(p.x, 0.0) / 0.52, 2.0)));
	float width = 0.29 * taper * nose;
	float body = (1.0 - smoothstep(width - 0.035, width + 0.035, abs(p.y - center)));
	body *= taper * nose;

	// Split the silhouette behind the head into two flickering tongues.
	float curl = sin(tail * 5.0 - phase * 17.0 + 1.8);
	float fork_center = center + (0.30 + curl * 0.13) * sin(clamp(tail, 0.0, 1.5) * 2.0);
	float fork_width = 0.12 * taper;
	float fork = 1.0 - smoothstep(fork_width * 0.3, fork_width + 0.022, abs(p.y - fork_center));
	fork *= taper * smoothstep(0.06, 0.42, tail);

	vec2 hot = (p - vec2(0.10, -0.015)) / vec2(0.41, 0.19);
	float core = 1.0 - smoothstep(0.26, 1.03, length(hot));
	float filament = exp(-abs(p.y - center) * 28.0) * taper * nose;
	float glow = exp(-dot(p * vec2(1.4, 2.3), p * vec2(1.4, 2.3)) * 2.7);
	float edge = smoothstep(0.0, 0.08, min(UV.y, 1.0 - UV.y));
	float opacity = max(max(body, fork * 0.9), glow * 0.44) * edge;

	vec3 cyan = vec3(0.025, 0.80, 0.70);
	vec3 teal = vec3(0.02, 0.29, 0.37);
	ALBEDO = mix(teal, cyan, clamp(max(body, fork) * 0.9 + filament * 0.42, 0.0, 1.0));
	ALBEDO = mix(ALBEDO, vec3(0.81, 1.0, 0.93) * 1.35, max(core, filament * 0.68));
	ALPHA = opacity;
}
