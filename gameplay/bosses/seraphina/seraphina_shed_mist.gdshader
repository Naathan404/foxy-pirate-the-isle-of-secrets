shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// The poison that bursts out of the shed skin. The rim is exactly where the poison starts.
uniform vec4 deep_color : source_color = vec4(0.05, 0.26, 0.12, 1.0);
uniform vec4 mist_color : source_color = vec4(0.30, 0.86, 0.30, 1.0);
uniform vec4 rim_color : source_color = vec4(0.78, 1.0, 0.36, 1.0);
// 0: only a warning on the ground. 1: the poison is out.
uniform float burst : hint_range(0.0, 1.0) = 0.0;
// How far the warning has filled up towards the burst.
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float radius_meters = 3.6;
uniform float seed_offset = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * radius_meters;
	float r = length(p) / radius_meters;
	if (r > 1.0) {
		discard;
	}
	// Two layers that swirl against each other.
	float turn = TIME * 0.35;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	float low = noise2(spin * p * 0.75 + seed_offset);
	float high = noise2(transpose(spin) * p * 1.7 - seed_offset + low * 1.4);
	float cloud = smoothstep(0.25, 0.80, low * 0.6 + high * 0.4);

	float rim = smoothstep(0.90, 0.945, r) * (1.0 - smoothstep(0.975, 1.0, r));
	float pulse = 0.80 + 0.20 * sin(TIME * 5.0);
	float fill = 1.0 - smoothstep(charge - 0.05, charge, r);
	float warning = max(rim * pulse, fill * 0.30);
	float poison = max(mix(0.46, 0.80, cloud), rim * pulse);

	vec3 mist = mix(deep_color.rgb, mist_color.rgb, cloud);
	vec3 color = mix(rim_color.rgb, mist, burst);
	ALBEDO = mix(color, rim_color.rgb, rim);
	ALPHA = mix(warning, poison, burst) * opacity;
}
