shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
// Flat on the ground: a crest of surf racing outward with a second ripple behind it, broken
// into foam, over a thin sheet of water that drains away.

uniform vec4 body_color : source_color = vec4(0.08, 0.66, 0.9, 1.0);
uniform vec4 foam_color : source_color = vec4(0.92, 1.0, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform vec4 ink_color : source_color = vec4(0.02, 0.2, 0.42, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float grow = 1.0 - pow(1.0 - progress, 2.6);
	float chop = (noise(vec2(angle * 5.0, progress * 6.0)) - 0.5) * 0.12;
	float front = 0.12 + grow * 0.82 + chop;
	float crest = 1.0 - smoothstep(0.0, 0.1 * (1.0 - progress * 0.6), abs(r - front));
	float second = 1.0 - smoothstep(0.0, 0.05, abs(r - front * 0.62));
	float foam = smoothstep(0.55, 0.8, noise(vec2(angle * 11.0 + r * 4.0, r * 14.0 - progress * 9.0)));
	float sheet = (1.0 - smoothstep(front - 0.1, front, r)) * (0.12 + foam * 0.3);
	float fade = pow(1.0 - progress, 1.15);
	// A dark trough ahead of the crest keeps the ring bold on pale sand.
	float trough = (1.0 - smoothstep(0.0, 0.07, abs(r - front - 0.09))) * (1.0 - crest);
	vec3 colour = mix(body_color.rgb, foam_color.rgb, clamp(crest + foam * 0.6, 0.0, 1.0));
	colour = mix(colour, ink_color.rgb, trough);
	ALBEDO = colour * 1.2;
	ALPHA = clamp(crest + second * 0.7 + sheet * 1.3 + trough * 0.65, 0.0, 1.0) * fade * step(r, 1.0);
}
