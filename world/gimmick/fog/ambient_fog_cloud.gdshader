shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform vec4 fog_color : source_color = vec4(0.90, 0.95, 0.93, 1.0);
uniform vec4 fog_shadow_color : source_color = vec4(0.52, 0.62, 0.63, 1.0);
uniform float fog_density : hint_range(0.0, 2.5) = 1.0;
uniform float base_cloud_opacity : hint_range(0.0, 0.95) = 0.68;
uniform float edge_fade : hint_range(0.0, 1.0) = 1.0;
uniform float seed_offset = 0.0;
uniform float fog_time = 0.0;
uniform float morph_speed : hint_range(0.0, 1.0) = 0.08;

void vertex() {
	float t = fog_time * max(morph_speed, 0.03);
	float wave_y = sin(VERTEX.x * 0.34 + t * 1.4 + seed_offset) * 0.04;
	wave_y += cos(VERTEX.z * 0.38 - t * 1.1 + seed_offset * 1.7) * 0.03;
	VERTEX.y += wave_y;
	VERTEX.x += sin(VERTEX.z * 0.28 + t * 0.8 + seed_offset) * 0.025;
	VERTEX.z += cos(VERTEX.x * 0.28 - t * 0.7 + seed_offset * 0.9) * 0.025;
}

float sample_cloud(vec2 uv_coord, float t) {
	vec2 base_p = uv_coord * 0.60 + vec2(seed_offset * 1.73, seed_offset * 0.91);
	float warp_a = texture(
		noise_texture, base_p * 0.72 + vec2(t * 0.12, -t * 0.08)
	).r;
	float warp_b = texture(
		noise_texture, base_p * 1.05 + vec2(-t * 0.09, t * 0.13 + 0.37)
	).r;
	vec2 gentle_drift = vec2(warp_a - 0.5, warp_b - 0.5) * 0.18;
	vec2 p_main = base_p + gentle_drift + vec2(t * 0.14, -t * 0.06);
	vec2 p_cross = base_p * 1.75 - gentle_drift * 0.5 + vec2(-t * 0.10, t * 0.12);
	float broad = texture(noise_texture, p_main).r;
	float medium = texture(noise_texture, p_cross).r;
	float soft_wisp = texture(
		noise_texture, base_p * 2.6 + gentle_drift * 0.8 + vec2(t * 0.14, t * 0.07)
	).r;
	return broad * 0.58 + medium * 0.29 + soft_wisp * 0.13;
}

void fragment() {
	if (fog_density <= 0.001 || edge_fade <= 0.001) {
		discard;
	}
	vec2 centered = UV * 2.0 - 1.0;
	float r_uv = length(centered);
	if (r_uv >= 0.98) {
		discard;
	}
	float r = length(centered * vec2(0.90, 1.06));

	float t = fog_time * morph_speed;
	float n_main = sample_cloud(UV, t);
	float n_lit = sample_cloud(UV + vec2(-0.055, -0.07), t);

	// Soft feather-light high clouds fading cleanly before reaching quad edges.
	float shape_dist = r + (n_main - 0.5) * 0.52;
	float silhouette = 1.0 - smoothstep(0.10, 0.88, shape_dist);
	float quad_guard = 1.0 - smoothstep(0.58, 0.96, r_uv);
	float core_alpha = (
		pow(clamp(silhouette * quad_guard, 0.0, 1.0), 1.25) * mix(0.65, 1.05, n_main)
	);
	float alpha = clamp(core_alpha * base_cloud_opacity * fog_density * edge_fade, 0.0, 0.86);
	if (alpha <= 0.004) {
		discard;
	}

	float relief = clamp(0.45 + (n_main - n_lit) * 3.0 + (0.32 - centered.y * 0.26), 0.0, 1.0);
	ALBEDO = mix(fog_shadow_color.rgb, fog_color.rgb, relief);
	ALPHA = alpha;
}
