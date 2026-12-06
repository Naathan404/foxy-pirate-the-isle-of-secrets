shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Ground warning of one band of Blubberbeard's Thunder Rings. An idle band shows only a faint
// outline, so the whole pattern is readable at once. An armed band fills from its inner edge
// outwards and strikes when full. After the strike it flashes and fades.

uniform vec4 ring_color : source_color = vec4(0.72, 0.38, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.94, 0.9, 1.0, 1.0);
// Radii as shares of the quad's half size.
uniform float inner_ratio = 0.0;
uniform float outer_ratio = 0.9;
uniform float armed : hint_range(0.0, 1.0) = 0.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float struck : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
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
	float r = length(centred);
	float angle = atan(centred.y, centred.x);
	float aa = fwidth(r) * 1.5;
	float band = smoothstep(inner_ratio - aa, inner_ratio + aa, r)
		* (1.0 - smoothstep(outer_ratio - aa, outer_ratio + aa, r));
	float crackle = noise2(vec2(angle * 9.0, TIME * 8.0)) - 0.5;
	float outer_rim = 1.0 - smoothstep(0.0, 0.012 + aa, abs(r - outer_ratio + crackle * 0.012));
	float inner_rim = (1.0 - smoothstep(0.0, 0.012 + aa, abs(r - inner_ratio + crackle * 0.012)))
		* step(0.001, inner_ratio);
	float rims = max(outer_rim, inner_rim);
	float width = max(outer_ratio - inner_ratio, 0.001);
	float local = (r - inner_ratio) / width;

	float alpha;
	vec3 color = ring_color.rgb;
	if (struck > 0.5) {
		float arcs = smoothstep(0.55, 0.9, noise2(vec2(angle * 14.0, r * 26.0 - TIME * 12.0)));
		alpha = band * (0.35 + arcs * 0.65) * fade + rims * fade;
		color = mix(ring_color.rgb, core_color.rgb, arcs + rims);
	} else if (armed > 0.5) {
		float pulse = 0.65 + 0.35 * sin(TIME * mix(9.0, 26.0, progress));
		float fill = (1.0 - step(progress, local)) * 0.34;
		float front = (1.0 - smoothstep(0.0, 0.07, abs(local - progress))) * 0.55;
		float cracks = smoothstep(0.68, 0.92, noise2(UV * 38.0 + vec2(seed))) * progress * 0.6;
		alpha = band * (0.14 + fill + front + cracks) + rims * pulse;
		color = mix(ring_color.rgb, core_color.rgb, front + progress * 0.3);
	} else {
		alpha = rims * 0.38 + band * 0.04;
	}
	ALBEDO = color;
	ALPHA = clamp(alpha, 0.0, 1.0) * ring_color.a;
}
