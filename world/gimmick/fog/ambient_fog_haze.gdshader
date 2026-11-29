shader_type canvas_item;
render_mode unshaded;

uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform vec4 fog_color : source_color = vec4(0.84, 0.90, 0.88, 1.0);
uniform vec4 fog_shadow_color : source_color = vec4(0.54, 0.64, 0.63, 1.0);
uniform float fog_density : hint_range(0.0, 2.5) = 1.0;
uniform float base_haze_opacity : hint_range(0.0, 1.0) = 0.50;
uniform float edge_haze_opacity : hint_range(0.0, 1.2) = 0.92;
uniform float cloud_layer_opacity : hint_range(0.0, 1.0) = 0.54;
uniform float center_clarity : hint_range(0.0, 1.0) = 0.28;
uniform float veil_vision_scale : hint_range(0.0, 1.0) = 1.0;
uniform float cloud_scale : hint_range(0.3, 3.0) = 1.0;
uniform float cloud_softness : hint_range(0.05, 1.0) = 0.42;
uniform vec2 drift_offset = vec2(0.0);
uniform vec2 parallax_offset = vec2(0.0);
uniform float fog_time = 0.0;
uniform float screen_aspect = 1.7778;

float sample_cloud_field(vec2 uv_coord, float morph_t) {
	float warp = texture(
		noise_texture, uv_coord * 0.72 + vec2(morph_t * 0.012, -morph_t * 0.009)
	).r;
	vec2 warped = uv_coord + vec2(warp - 0.5, (1.0 - warp) - 0.5) * 0.24;
	float broad = texture(noise_texture, warped).r;
	float detail = texture(
		noise_texture, warped * 2.15 + vec2(-morph_t * 0.016, morph_t * 0.011)
	).r;
	return broad * 0.66 + detail * 0.34;
}

void fragment() {
	if (fog_density <= 0.001 || veil_vision_scale <= 0.001) {
		discard;
	}

	vec2 p = vec2(UV.x * screen_aspect, UV.y) * cloud_scale + parallax_offset;

	// Layer 1: broad slow-drifting atmospheric mist bank.
	float far_field = sample_cloud_field(p * 0.42 + drift_offset * 0.55, fog_time);
	float far_clouds = smoothstep(
		0.30 - cloud_softness * 0.16,
		0.78 + cloud_softness * 0.16,
		far_field
	);

	// Layer 2: nearer drifting billowing clouds with soft top-lit shading.
	vec2 near_uv = p * 0.62 + drift_offset * 1.15 + vec2(0.31, 0.67);
	float near_field = sample_cloud_field(near_uv, fog_time * 1.2);
	float near_lit = sample_cloud_field(near_uv + vec2(-0.03, -0.038), fog_time * 1.2);
	float near_clouds = smoothstep(
		0.40 - cloud_softness * 0.18,
		0.80 + cloud_softness * 0.14,
		near_field
	);
	float relief = clamp(0.48 + (near_field - near_lit) * 3.4 + near_clouds * 0.24, 0.0, 1.0);

	vec2 centered = UV * 2.0 - 1.0;
	float radial = length(centered * vec2(0.92, 1.0));
	float edge = smoothstep(0.08, 0.72, radial);
	float effective_clarity = mix(0.62, center_clarity, veil_vision_scale);
	float center_mask = mix(1.0 - effective_clarity * 0.72, 1.0, edge);

	float veil = (base_haze_opacity + edge * edge_haze_opacity) * center_mask;
	float clouds = (far_clouds * 0.55 + near_clouds * 0.82) * cloud_layer_opacity;
	clouds *= mix(1.0 - effective_clarity * 0.40, 1.18, edge);

	float alpha = clamp((veil + clouds) * fog_density * veil_vision_scale, 0.0, 0.96);
	float tone_mix = clamp(mix(far_field, relief, near_clouds * 0.65 + 0.25), 0.0, 1.0);
	vec3 col = mix(fog_shadow_color.rgb, fog_color.rgb, tone_mix);
	COLOR = vec4(col, alpha);
}
