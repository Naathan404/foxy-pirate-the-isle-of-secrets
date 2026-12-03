shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
// A ribbon of living water: UV.x runs along it in metres, UV.y across. A white-hot spine,
// a coloured body and foam streaks that race along it. Blended, not added, so it still
// reads on bright sand.

uniform vec4 body_color : source_color = vec4(0.1, 0.72, 0.95, 1.0);
uniform vec4 core_color : source_color = vec4(0.9, 1.0, 1.0, 1.0);
uniform float flow_speed = 9.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float flow = noise(vec2(UV.x * 3.2 - TIME * flow_speed, UV.y * 3.0));
	float edge = 1.0 - smoothstep(0.35 + flow * 0.5, 1.0, across);
	float spine = 1.0 - smoothstep(0.05, 0.34, across);
	float foam = smoothstep(0.62, 0.86, noise(vec2(UV.x * 7.0 - TIME * flow_speed * 1.6, UV.y * 6.0)));
	vec3 colour = mix(body_color.rgb, core_color.rgb, clamp(spine + foam * 0.8, 0.0, 1.0));
	ALBEDO = colour * 1.35;
	// COLOR.a tapers the ribbon along its length.
	ALPHA = clamp(edge * (0.55 + flow * 0.45) + spine * 0.4, 0.0, 1.0) * strength * COLOR.a;
}
