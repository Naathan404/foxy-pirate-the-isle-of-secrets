shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform sampler2D fog_field_texture : repeat_disable, filter_linear;
uniform mat4 zone_inv_transform = mat4(1.0);
uniform vec2 field_span = vec2(20.7, 18.7);
uniform vec4 fog_color : source_color = vec4(0.86, 0.91, 0.89, 1.0);
uniform vec4 fog_shadow_color : source_color = vec4(0.58, 0.67, 0.66, 1.0);
uniform float density : hint_range(0.0, 1.5) = 1.0;
uniform float churn_speed : hint_range(0.0, 1.5) = 0.10;
uniform float puff_sway_amplitude : hint_range(0.0, 1.5) = 0.18;
uniform float fog_time = 0.0;
uniform float player_eye_height = 0.9;
uniform vec2 sightline_step_local_xz = vec2(0.0, 1.0);
uniform float reveal_softness : hint_range(0.1, 10.0) = 2.6;
uniform float cleared_residual_opacity : hint_range(0.0, 0.75) = 0.20;

varying vec3 world_pos;
varying float puff_seed;
varying float puff_tint;
varying float puff_alpha;

void vertex() {
	vec3 anchor_world = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	puff_seed = INSTANCE_CUSTOM.x;
	float phase = puff_seed * 6.2831853;
	float height_ratio = INSTANCE_CUSTOM.y;
	puff_tint = INSTANCE_CUSTOM.z;
	puff_alpha = INSTANCE_CUSTOM.w;

	float t = fog_time * max(churn_speed, 0.03) * 1.8;
	vec3 sway = vec3(
		sin(t * 0.95 + phase) * puff_sway_amplitude,
		cos(t * 0.72 + phase * 1.4) * puff_sway_amplitude * 0.30,
		cos(t * 0.84 + phase * 0.7) * puff_sway_amplitude
	);
	float breath = 1.0 + sin(t * 0.65 + phase * 1.9 + height_ratio * 1.5) * 0.05;
	vec3 center_world = anchor_world + sway;

	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * (sx * breath), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * (sy * breath), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * (sx * breath), 0.0),
		vec4(center_world, 1.0)
	);
	world_pos = (INV_VIEW_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

float sample_puff_noise(vec2 uv_coord, float seed, float t) {
	vec2 centered = uv_coord - vec2(0.5);
	float ang = sin(t * 0.85 + seed * 6.2831853) * 0.16;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 spun = vec2(ca * centered.x - sa * centered.y, sa * centered.x + ca * centered.y) + vec2(0.5);
	vec2 p = spun * 0.55 + vec2(seed * 3.71 + t * 0.18, seed * 1.93 - t * 0.13);
	float broad = texture(noise_texture, p).r;
	float detail = texture(noise_texture, p * 2.05 + vec2(-t * 0.14, t * 0.16)).r;
	return broad * 0.65 + detail * 0.35;
}

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float r = length(centered);
	if (r > 1.0) {
		discard;
	}

	float t = fog_time * churn_speed;
	float n_main = sample_puff_noise(UV, puff_seed, t);
	float n_lit = sample_puff_noise(UV + vec2(-0.06, -0.08), puff_seed, t);

	float shape_dist = r + (n_main - 0.5) * 0.58;
	float billow_mask = pow(1.0 - smoothstep(0.14, 0.94, shape_dist), 1.35);
	float base_alpha = billow_mask * puff_alpha * density;
	if (base_alpha <= 0.004) {
		discard;
	}

	vec3 local_pos = (zone_inv_transform * vec4(world_pos, 1.0)).xyz;
	float floor_fade = smoothstep(0.08, 0.88, local_pos.y);
	if (floor_fade <= 0.004) {
		discard;
	}
	float dy = local_pos.y - player_eye_height;
	vec2 proj_local_xz = local_pos.xz - sightline_step_local_xz * dy;
	float jitter_span = max(reveal_softness * 0.50, 0.52);
	vec2 uv_jitter = vec2((n_main - 0.5) * jitter_span) / max(field_span, vec2(1.0));
	vec2 field_uv = clamp(proj_local_xz / max(field_span, vec2(1.0)) + vec2(0.5) + uv_jitter, vec2(0.002), vec2(0.998));
	float field_val = texture(fog_field_texture, field_uv).r;
	float field_soft = clamp(field_val + (n_main - 0.5) * 0.36 * sin(clamp(field_val, 0.0, 1.0) * 3.14159), 0.0, 1.0);
	float reveal_mask = smoothstep(0.0, 1.0, field_soft);
	float effective_reveal = mix(clamp(cleared_residual_opacity, 0.0, 0.75) * 0.32, 1.0, reveal_mask);

	float alpha = clamp(base_alpha * floor_fade * effective_reveal, 0.0, 0.58);
	if (alpha <= 0.004) {
		discard;
	}

	float relief = clamp(0.42 + (n_main - n_lit) * 3.6 + (0.45 - centered.y * 0.42) + puff_tint * 0.22, 0.0, 1.0);
	ALBEDO = mix(fog_shadow_color.rgb, fog_color.rgb, relief);
	ALPHA = alpha;
}
