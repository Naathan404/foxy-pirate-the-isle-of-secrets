shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Ground warning for a StormStrike. Before the strike a bright rim pulses while a disc fills
// inward-out to show the time left; after it, the same quad becomes a fading scorch mark.
// look 0 = lightning (crackling blue rim), 1 = ember vent (smouldering orange cracks),
// 2 = sea geyser (foam bubbling up through the sand).

uniform vec4 ring_color : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform vec4 scorch_color : source_color = vec4(0.04, 0.05, 0.07, 0.62);
// Hit radius as a share of the quad's half size.
uniform float radius_ratio = 0.77;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float struck : hint_range(0.0, 1.0) = 0.0;
uniform float scorch : hint_range(0.0, 1.0) = 1.0;
uniform int look = 0;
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

void fragment() {
	vec2 centred = (UV - 0.5) * 2.0;
	float r = length(centred) / radius_ratio;
	float angle = atan(centred.y, centred.x);
	float aa = fwidth(r) * 1.5;

	if (struck < 0.5) {
		// Crackle wobbles the rim so it reads as energy, not a UI circle.
		float crackle = noise2(vec2(angle * 3.0, TIME * 7.0)) - 0.5;
		float rim_r = 1.0 + crackle * (look == 0 ? 0.05 : 0.025);
		float rim = 1.0 - smoothstep(0.0, 0.05 + aa, abs(r - rim_r));
		float pulse = 0.65 + 0.35 * sin(TIME * mix(9.0, 26.0, progress));
		float fill_edge = progress;
		float fill = (1.0 - smoothstep(fill_edge - 0.02 - aa, fill_edge + aa, r)) * 0.32;
		float front = (1.0 - smoothstep(0.0, 0.05 + aa, abs(r - fill_edge))) * 0.55;
		float inside = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
		float alpha = rim * pulse + (fill + front) * inside;
		vec3 color = mix(ring_color.rgb, core_color.rgb, front + progress * 0.3);
		if (look == 1) {
			// Vent cracks glow through the ground as the eruption nears.
			float cracks = smoothstep(0.62, 0.9, noise2(UV * 9.0 + vec2(seed)));
			alpha += cracks * inside * progress * 0.7;
		}
		if (look == 2) {
			// Foam bubbles boil up harder as the water rises.
			float foam = smoothstep(0.66, 0.84, noise2(UV * 14.0 + vec2(seed, -TIME * 3.0)));
			float boil = foam * inside * (0.25 + progress * 0.75);
			alpha += boil;
			color = mix(color, core_color.rgb, clamp(boil, 0.0, 1.0));
		}
		ALBEDO = color;
		ALPHA = clamp(alpha, 0.0, 1.0) * ring_color.a;
	} else {
		// Scorch: a dark blot with a hot rim cooling down, broken up so it looks burnt.
		float blot = 1.0 - smoothstep(0.55, 1.05, r + (noise2(UV * 7.0) - 0.5) * 0.35);
		float embers = smoothstep(0.7, 0.95, noise2(UV * 16.0 + vec2(seed))) * blot;
		float hot = scorch * scorch;
		ALBEDO = mix(scorch_color.rgb, ring_color.rgb, embers * hot);
		ALPHA = clamp(blot * scorch_color.a * scorch + embers * hot * 0.8, 0.0, 1.0);
	}
}
