shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Jagged cracks that run outwards from the center of a flat square.
uniform vec4 crack_color : source_color = vec4(0.05, 0.03, 0.06, 0.9);
uniform vec4 glow_color : source_color = vec4(0.70, 0.30, 1.0, 1.0);
uniform float glow_strength : hint_range(0.0, 2.0) = 1.0;
uniform float growth : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float branches : hint_range(3.0, 16.0) = 9.0;
uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345 + seed * 17.13) * 47453.5453);
}

float wobble(float n, float r) {
	float x = r * 6.0 + hash(n) * 20.0;
	float base = floor(x);
	return mix(hash(base + n * 7.0), hash(base + 1.0 + n * 7.0), smoothstep(0.0, 1.0, fract(x))) - 0.5;
}

void fragment() {
	// The curves below need room to grow, and closed cracks show nothing.
	if (growth < 0.02) {
		discard;
	}
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x) / TAU + 0.5;
	float line = 0.0;
	float halo = 0.0;
	for (int i = 0; i < 16; i++) {
		if (float(i) >= branches) {
			break;
		}
		float n = float(i) + 1.0;
		float reach = (0.55 + 0.42 * hash(n + 3.0)) * growth;
		float at = (n + (hash(n) - 0.5) * 0.7) / branches + wobble(n, r) * 0.055;
		float off = abs(fract(turn - at + 0.5) - 0.5) * TAU * r;
		float width = 0.045 * (1.0 - smoothstep(0.0, reach, r));
		line = max(line, (1.0 - smoothstep(width * 0.6, width + 0.006, off)) * step(r, reach));
		halo = max(halo, (1.0 - smoothstep(0.0, width + 0.10, off)) * (1.0 - smoothstep(reach * 0.5, reach, r)));
	}
	float core = 1.0 - smoothstep(0.03, 0.16 * growth + 0.06, r);
	float pulse = 0.72 + 0.28 * sin(TIME * 5.0 - r * 7.0);
	float light = halo * glow_strength * pulse;
	float dark = max(line, core * 0.75);
	ALBEDO = mix(glow_color.rgb, crack_color.rgb, clamp(dark - light * 0.35, 0.0, 1.0));
	ALPHA = clamp(max(dark * crack_color.a, light * 0.62), 0.0, 1.0) * (1.0 - fade);
}
