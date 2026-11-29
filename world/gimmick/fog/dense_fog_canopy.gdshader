shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform sampler2D fog_field_texture : repeat_disable, filter_linear;
uniform vec2 zone_size = vec2(14.0, 12.0);
uniform vec2 field_span = vec2(20.7, 18.7);
uniform float edge_softness : hint_range(0.1, 8.0) = 2.6;
uniform float slice_index_ratio : hint_range(0.0, 1.0) = 0.5;
uniform float slice_height_meters = 0.14;
uniform float canopy_slice_count = 6.0;
uniform vec4 fog_color : source_color = vec4(0.86, 0.91, 0.89, 1.0);
uniform vec4 fog_shadow_color : source_color = vec4(0.58, 0.67, 0.66, 1.0);
uniform float density : hint_range(0.0, 1.5) = 1.0;
uniform float churn_speed : hint_range(0.0, 1.5) = 0.10;
uniform float fog_time = 0.0;
uniform float player_eye_height = 0.9;
uniform vec2 sightline_step_local_xz = vec2(0.0, 1.0);
uniform float reveal_softness : hint_range(0.1, 10.0) = 2.6;
uniform float cleared_residual_opacity : hint_range(0.0, 0.75) = 0.22;

varying vec3 local_pos;
varying vec3 world_pos;

void vertex() {
	vec3 displaced = VERTEX;
	float t = fog_time * max(churn_speed, 0.03);
	float phase = slice_index_ratio * 2.4;
	float wave_y = sin(VERTEX.x * 0.30 + t * 1.5 + phase) + cos(VERTEX.z * 0.28 - t * 1.2);
	displaced.y += wave_y * (0.02 + 0.035 * slice_index_ratio);
	displaced.x += sin(VERTEX.z * 0.22 + t * 1.0 + phase) * 0.05 * (0.3 + slice_index_ratio);
	displaced.z += cos(VERTEX.x * 0.20 - t * 0.9 + phase) * 0.05 * (0.3 + slice_index_ratio);
	world_pos = (MODEL_MATRIX * vec4(displaced, 1.0)).xyz;
	local_pos = displaced;
	VERTEX = displaced;
}

float sample_billow(vec2 world_xz, float t, float layer_ratio) {
	vec2 base_uv = world_xz * 0.068;
	float warp_x = texture(
		noise_texture, base_uv * 0.68 + vec2(t * 0.10, -t * 0.07 + layer_ratio * 0.17)
	).r;
	float warp_y = texture(
		noise_texture, base_uv * 0.92 + vec2(-t * 0.08, t * 0.11 + layer_ratio * 0.29)
	).r;
	vec2 gentle_drift = vec2(warp_x - 0.5, warp_y - 0.5) * 0.15;
	vec2 uv_a = base_uv + gentle_drift + vec2(t * 0.10, t * 0.04);
	vec2 uv_b = base_uv * 2.05 - gentle_drift * 0.6 + vec2(-t * 0.08, t * 0.11);
	float broad = texture(noise_texture, uv_a + vec2(layer_ratio * 0.13)).r;
	float medium = texture(noise_texture, uv_b + vec2(layer_ratio * 0.31, 0.43)).r;
	float fine = texture(
		noise_texture, base_uv * 3.8 + gentle_drift + vec2(t * 0.12, -t * 0.09)
	).r;
	return broad * 0.52 + medium * 0.33 + fine * 0.15;
}

void fragment() {
	float corner_round = min(min(zone_size.x, zone_size.y) * 0.42, edge_softness * 1.45);
	vec2 q = abs(local_pos.xz) - max(zone_size * 0.5 - vec2(corner_round), vec2(0.0));
	float box_dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner_round;

	float t = fog_time * churn_speed;
	float cloud_field = sample_billow(world_pos.xz, t, slice_index_ratio);
	float cloud_lit = sample_billow(world_pos.xz + vec2(-0.65, -0.80), t, slice_index_ratio);
	float relief = clamp(0.46 + (cloud_field - cloud_lit) * 3.8 + slice_index_ratio * 0.36, 0.0, 1.0);

	// Silky, airy outer perimeter feathering compensated for 6-layer alpha stacking.
	float slice_inset = mix(-edge_softness * 0.06, edge_softness * 0.38, slice_index_ratio);
	float edge_wobble = (cloud_field - 0.5) * edge_softness * 2.25;
	float edge_dist = box_dist + slice_inset + edge_wobble;
	float zone_mask = 1.0 - smoothstep(-edge_softness * 1.05, edge_softness * 1.22, edge_dist);
	float mesh_guard = 1.0 - smoothstep(edge_softness * 0.85, edge_softness * 1.36, box_dist);
	zone_mask = pow(clamp(zone_mask * mesh_guard, 0.0, 1.0), 2.65);
	if (zone_mask <= 0.004) {
		discard;
	}

	// Smoothly ramp fog opacity outward right from player's position to full opacity.
	float dy = (slice_height_meters + local_pos.y) - player_eye_height;
	vec2 proj_local_xz = local_pos.xz - sightline_step_local_xz * dy;
	vec2 uv_jitter = vec2((cloud_field - 0.5) * (reveal_softness * 0.44)) / max(field_span, vec2(1.0));
	vec2 field_uv = clamp(proj_local_xz / max(field_span, vec2(1.0)) + vec2(0.5) + uv_jitter, vec2(0.002), vec2(0.998));
	float field_val = texture(fog_field_texture, field_uv).r;
	float rim_curl = (cloud_field - 0.5) * 0.34 * (1.0 - abs(field_val * 2.0 - 1.0));
	float field_soft = clamp(field_val + rim_curl, 0.0, 1.0);
	float grad_curve = pow(smoothstep(0.0, 1.0, field_soft), 1.15);

	float residual_wisp = clamp(cleared_residual_opacity, 0.0, 0.75) * mix(0.65, 1.25, cloud_field);
	float target_total = mix(clamp(residual_wisp, 0.0, 0.85), 1.0, grad_curve);
	float slice_reveal = 1.0 - pow(
		1.0 - clamp(target_total, 0.0, 0.996),
		1.0 / max(canopy_slice_count, 1.0)
	);
	float effective_reveal = mix(slice_reveal, 1.0, smoothstep(0.75, 0.98, grad_curve));
	if (effective_reveal <= 0.004) {
		discard;
	}

	float base_slice_alpha = mix(0.97, 0.85, slice_index_ratio);
	float cloud_opacity = mix(base_slice_alpha * 0.86, 0.99, cloud_field);
	float alpha = clamp(zone_mask * effective_reveal * cloud_opacity * density, 0.0, 0.98);
	if (alpha <= 0.004) {
		discard;
	}

	ALBEDO = mix(fog_shadow_color.rgb, fog_color.rgb, relief);
	ALPHA = alpha;
}
