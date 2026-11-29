shader_type canvas_item;

uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform vec4 fog_color : source_color = vec4(0.86, 0.92, 0.90, 1.0);
uniform vec4 fog_shadow_color : source_color = vec4(0.56, 0.66, 0.65, 1.0);
uniform float fog_density : hint_range(0.0, 2.5) = 1.0;
uniform float base_haze_opacity : hint_range(0.0, 0.8) = 0.14;
uniform float edge_haze_opacity : hint_range(0.0, 0.9) = 0.28;
uniform float center_clarity : hint_range(0.0, 1.0) = 0.48;
uniform vec2 drift_offset = vec2(0.0);
uniform vec2 parallax_offset = vec2(0.0);

float sample_haze(vec2 uv_coord, vec2 flow, float scale_mul) {
	vec2 p = uv_coord * scale_mul + flow;
	float warp = texture(noise_texture, p * 0.72 + vec2(flow.y * 0.4, -flow.x * 0.3)).r;
	vec2 warped = p + vec2(warp - 0.5, (1.0 - warp) - 0.5) * 0.14;
	float broad = texture(noise_texture, warped).r;
	float soft_detail = texture(noise_texture, warped * 1.9 + vec2(0.29, 0.61)).r;
	return broad * 0.68 + soft_detail * 0.32;
}

void fragment() {
	if (fog_density <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 centered = UV * 2.0 - 1.0;
		float radial = clamp(length(centered * vec2(0.88, 1.06)), 0.0, 1.45);
		float edge_mask = smoothstep(0.18, 1.18, radial);

		vec2 base_uv = UV + parallax_offset;
		float veil_a = sample_haze(base_uv, drift_offset, 1.35);
		float veil_b = sample_haze(
			base_uv + vec2(0.37, 0.19),
			drift_offset * vec2(-0.62, 0.78),
			2.10
		);
		float mist_field = veil_a * 0.62 + veil_b * 0.38;

		float clarity_mul = mix(1.0 - center_clarity * 0.65, 1.0, edge_mask);
		float radial_opacity = mix(base_haze_opacity, edge_haze_opacity, edge_mask);
		float mottled = radial_opacity * mix(0.68, 1.18, mist_field) * clarity_mul;
		float alpha = clamp(mottled * fog_density, 0.0, 0.78);

		vec3 tint = mix(fog_shadow_color.rgb, fog_color.rgb, clamp(mist_field * 0.85 + 0.12, 0.0, 1.0));
		COLOR = vec4(tint, alpha);
	}
}
