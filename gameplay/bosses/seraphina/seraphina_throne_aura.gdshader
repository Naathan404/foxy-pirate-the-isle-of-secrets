shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// Grounded contact shadow and smooth swirling cursed miasma beneath Queen Seraphina's throne.
uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform vec4 shadow_color : source_color = vec4(0.02, 0.03, 0.025, 0.84);
uniform vec4 curse_color : source_color = vec4(0.24, 0.78, 0.16, 0.52);
uniform float curse_intensity : hint_range(0.0, 2.0) = 0.75;
uniform float swirl_speed : hint_range(0.0, 2.0) = 0.28;


float sample_swirl(vec2 p, float t) {
	float ca = cos(t * 0.24);
	float sa = sin(t * 0.24);
	vec2 p_rot = vec2(p.x * ca - p.y * sa, p.x * sa + p.y * ca);
	vec2 uv_a = p_rot * 0.22 + vec2(t * 0.055, -t * 0.04);
	vec2 uv_b = p * 0.34 + vec2(-t * 0.045, t * 0.05);
	float warp_x = texture(noise_texture, uv_a).r - 0.5;
	float warp_y = texture(noise_texture, uv_b).r - 0.5;
	vec2 warped_uv = p_rot * 0.28 + vec2(warp_x, warp_y) * 0.22 + vec2(t * 0.03, -t * 0.025);
	float broad = texture(noise_texture, warped_uv).r;
	float detail = texture(noise_texture, warped_uv * 1.85 + vec2(-t * 0.04, t * 0.035)).r;
	return broad * 0.64 + detail * 0.36;
}


void fragment() {
	vec2 raw_p = (UV - vec2(0.5)) * 2.0;
	float uv_dist = length(raw_p);
	float quad_guard = 1.0 - smoothstep(0.52, 0.96, uv_dist);
	if (quad_guard <= 0.004) {
		discard;
	}

	vec2 p = vec2(raw_p.x, raw_p.y * 1.16);
	float dist = length(p);
	float t = TIME * swirl_speed;
	float miasma_raw = sample_swirl(p, t);
	float dist_warped = dist + (miasma_raw - 0.5) * 0.40;
	float miasma = smoothstep(0.24, 0.76, miasma_raw);

	// Soft wide contact shadow directly under the coiled snake base and roots.
	float contact = (1.0 - smoothstep(0.12, 0.64, dist_warped)) * quad_guard;

	// Diffused cursed ground mist fading softly outward with zero blocky cells.
	float aura_ring = smoothstep(0.08, 0.36, dist_warped)
		* (1.0 - smoothstep(0.42, 0.96, dist_warped))
		* quad_guard;
	float pulse = 0.86 + 0.14 * sin(TIME * 2.0 - dist * 3.8);
	float glow_alpha = aura_ring * miasma * curse_intensity * curse_color.a * pulse * 0.72;

	float total_alpha = clamp(contact * shadow_color.a + glow_alpha * (1.0 - contact * 0.65), 0.0, 0.92);
	if (total_alpha < 0.008) {
		discard;
	}

	vec3 color = mix(shadow_color.rgb, curse_color.rgb, clamp(glow_alpha / max(total_alpha, 0.001), 0.0, 1.0));
	ALBEDO = color;
	EMISSION = curse_color.rgb * glow_alpha * 0.48;
	ALPHA = total_alpha;
}
