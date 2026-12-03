shader_type canvas_item;
render_mode blend_mix, unshaded;

// Peripheral cue for full Chaos: violet light breathing out of the screen's bottom-right corner,
// plus one shockwave from the Chaos gauge at the moment it fills. Sizes are in screen pixels.

uniform vec4 glow_color : source_color = vec4(0.62, 0.2, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.62, 1.0, 1.0);
uniform vec2 rect_pixels = vec2(760.0, 560.0);
uniform vec2 gauge_pixels = vec2(680.0, 470.0);
uniform float reach_pixels = 500.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float beat : hint_range(0.0, 1.0) = 0.0;
uniform float burst : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 pixel = UV * rect_pixels;
	vec2 from_corner = rect_pixels - pixel;
	float angle = atan(from_corner.y, from_corner.x);
	// Slow tongues keep the edge of the light moving.
	float tongues = noise2(vec2(angle * 7.0, TIME * 1.6)) - 0.5;
	float reach = reach_pixels * (0.86 + beat * 0.14 + tongues * 0.28);
	float distance_ratio = length(from_corner * vec2(0.86, 1.0)) / reach;
	float glow = pow(clamp(1.0 - distance_ratio, 0.0, 1.0), 1.25);
	float edge = max(1.0 - from_corner.x / 26.0, 1.0 - from_corner.y / 26.0);
	edge = clamp(edge, 0.0, 1.0) * clamp(1.25 - distance_ratio * 0.75, 0.0, 1.0);

	float body = glow * (0.72 + beat * 0.34) + edge * (0.55 + beat * 0.4);
	vec3 colour = mix(glow_color.rgb, hot_color.rgb, clamp(glow * beat + edge * 0.6, 0.0, 1.0));
	float alpha = clamp(body, 0.0, 0.92) * strength;

	if (burst < 1.0) {
		float travel = 1.0 - pow(1.0 - burst, 3.0);
		float radius = mix(60.0, 520.0, travel);
		float thickness = mix(46.0, 6.0, burst);
		float ring = 1.0 - smoothstep(thickness * 0.4, thickness,
			abs(length(pixel - gauge_pixels) - radius));
		float ring_alpha = ring * (1.0 - burst);
		colour = mix(colour, hot_color.rgb, ring_alpha);
		alpha = max(alpha, ring_alpha);
	}
	// Never ends on a hard edge where the quad stops.
	alpha *= smoothstep(0.0, 70.0, pixel.x) * smoothstep(0.0, 70.0, pixel.y);
	COLOR = vec4(colour, alpha);
}
