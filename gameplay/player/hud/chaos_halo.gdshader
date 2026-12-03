shader_type canvas_item;
render_mode blend_mix, unshaded;

// Full-Chaos halo behind the gauge: violet flames licking off the rim, slowly turning rays and a
// sonar ring sent out on every heartbeat. Drawn in screen pixels around the gauge centre.

uniform vec4 flame_color : source_color = vec4(0.66, 0.18, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.8, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.17, 0.03, 0.26, 1.0);
uniform float size_pixels = 380.0;
uniform float rim_pixels = 76.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float beat : hint_range(0.0, 1.0) = 0.0;
uniform float wave : hint_range(0.0, 1.0) = 1.0;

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

void paint(inout vec4 under, vec3 colour, float amount) {
	float alpha = clamp(amount, 0.0, 1.0);
	float total = alpha + under.a * (1.0 - alpha);
	under.rgb = (colour * alpha + under.rgb * under.a * (1.0 - alpha)) / max(total, 0.0001);
	under.a = total;
}

void fragment() {
	vec2 p = (UV - 0.5) * size_pixels;
	float r = length(p);
	// Noise is sampled on a circle so the flames have no seam.
	vec2 around = p / max(r, 0.001);
	float outside = r - rim_pixels;
	vec4 result = vec4(0.0);

	float turn = atan(p.y, p.x) + TIME * 0.55;
	float rays = smoothstep(0.55, 1.0, sin(turn * 11.0));
	float ray_fade = clamp(1.0 - outside / (74.0 + beat * 34.0), 0.0, 1.0) * step(0.0, outside);
	paint(result, hot_color.rgb, rays * ray_fade * (0.35 + beat * 0.4));

	float lick = noise2(around * 4.5 + vec2(0.0, -TIME * 2.6))
		* 0.65 + noise2(around * 11.0 + vec2(TIME * 3.4, 0.0)) * 0.35;
	// Flames reach higher on the upper side, like fire.
	float climb = 1.0 + max(-around.y, 0.0) * 0.55;
	float height = (8.0 + lick * lick * 46.0) * climb * (0.85 + beat * 0.4);
	float flame = 1.0 - smoothstep(height - 2.0, height, outside);
	float inked = 1.0 - smoothstep(height + 2.5, height + 4.5, outside);
	paint(result, ink_color.rgb, inked * 0.9);
	float heat = clamp(1.0 - outside / max(height, 1.0), 0.0, 1.0);
	vec3 body = mix(flame_color.rgb, hot_color.rgb, step(0.62, heat + beat * 0.12));
	paint(result, body, flame);

	if (wave < 1.0) {
		float ring_radius = rim_pixels + 12.0 + (1.0 - pow(1.0 - wave, 2.0)) * 100.0;
		float thickness = mix(9.0, 2.0, wave);
		float ring = 1.0 - smoothstep(thickness - 1.5, thickness, abs(r - ring_radius));
		paint(result, hot_color.rgb, ring * (1.0 - wave));
	}
	// The gauge itself covers the middle; keep the halo off its dark face.
	result.a *= smoothstep(rim_pixels - 22.0, rim_pixels - 10.0, r) * strength;
	result.a *= 1.0 - smoothstep(size_pixels * 0.46, size_pixels * 0.5, r);
	COLOR = result;
}
