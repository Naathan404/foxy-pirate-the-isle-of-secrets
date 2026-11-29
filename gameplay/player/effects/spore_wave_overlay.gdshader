shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 wave_color : source_color = vec4(0.68, 0.24, 0.96, 1.0);
uniform vec4 glow_color : source_color = vec4(0.95, 0.58, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float screen_aspect = 1.7778;
uniform float phase_seed = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	if (intensity <= 0.002) {
		discard;
	}

	vec2 uv = SCREEN_UV;
	vec2 centered = (uv - vec2(0.5)) * vec2(screen_aspect, 1.0);
	float dist = length(centered);
	float t = TIME + phase_seed;

	// Undulating screen-wide toxic wave trains (no rotating spiral).
	float wave_primary = sin(uv.y * 13.5 + uv.x * 2.6 - t * 4.2);
	float wave_secondary = cos(uv.y * 8.2 - uv.x * 4.4 + t * 3.1);
	float wave_crest = pow(0.5 + 0.5 * (wave_primary * 0.62 + wave_secondary * 0.38), 1.65);

	float edge_weight = smoothstep(0.08, 0.92, dist);
	float peripheral_glow = smoothstep(0.24, 1.05, dist);

	// Dizzy refraction warp + slow swaying horizon drift.
	float warp_scale = intensity * mix(0.006, 0.017, edge_weight);
	vec2 warp_offset = vec2(
		wave_primary * 0.85 + sin(t * 2.4 + uv.y * 5.0) * 0.45,
		wave_secondary * 0.65 + cos(t * 1.9 + uv.x * 4.0) * 0.35
	) * warp_scale;
	vec2 warped_uv = clamp(uv + warp_offset, vec2(0.002), vec2(0.998));

	// Astigmatic crossed directional blur + ghosted double-vision + chromatic split.
	float astigm_angle = 0.52 + sin(t * 1.35) * 0.42;
	vec2 smear_axis = vec2(cos(astigm_angle), sin(astigm_angle) * screen_aspect);
	vec2 ortho_axis = vec2(-sin(astigm_angle), cos(astigm_angle) * screen_aspect);
	float smear_dist = intensity * mix(0.0045, 0.0155, 0.45 + 0.55 * wave_crest);
	vec2 primary_shift = smear_axis * smear_dist;
	vec2 double_shift = ortho_axis * (smear_dist * 0.78);
	vec2 chroma_shift = vec2(smear_dist * 0.55, -smear_dist * 0.25);

	vec3 base_sample = texture(screen_texture, warped_uv).rgb;
	vec3 streak_a = texture(
		screen_texture, clamp(warped_uv + primary_shift, vec2(0.002), vec2(0.998))
	).rgb;
	vec3 streak_b = texture(
		screen_texture, clamp(warped_uv - primary_shift, vec2(0.002), vec2(0.998))
	).rgb;
	vec3 ghost_sample = texture(
		screen_texture, clamp(warped_uv + double_shift, vec2(0.002), vec2(0.998))
	).rgb;
	float r_chroma = texture(
		screen_texture, clamp(warped_uv + chroma_shift, vec2(0.002), vec2(0.998))
	).r;
	float b_chroma = texture(
		screen_texture, clamp(warped_uv - chroma_shift, vec2(0.002), vec2(0.998))
	).b;

	vec3 blurred = (
		base_sample * 0.34
		+ streak_a * 0.22
		+ streak_b * 0.22
		+ ghost_sample * 0.22
	);
	vec3 astigmatic = mix(blurred, vec3(r_chroma, blurred.g, b_chroma), 0.38 * intensity);

	// Fine dizzy visual static / toxin noise flicker.
	float grain = hash21(uv * vec2(420.0, 260.0) + vec2(floor(t * 24.0) * 1.37)) - 0.5;
	astigmatic += grain * (0.045 * intensity);

	// Luminous purple waves and soft glowing violet aura along wave crests and border.
	float wave_band = smoothstep(0.42, 0.96, wave_crest) * mix(0.32, 1.0, peripheral_glow);
	vec3 purple_tint = mix(wave_color.rgb, glow_color.rgb, wave_crest);
	float glow_pulse = 0.85 + 0.15 * sin(t * 5.4);
	vec3 lit_scene = mix(
		astigmatic,
		astigmatic * mix(vec3(1.0), purple_tint * 1.18, 0.42 * intensity),
		intensity
	);
	lit_scene += purple_tint * ((wave_band * 0.34 + peripheral_glow * 0.22) * intensity * glow_pulse);

	COLOR = vec4(clamp(lit_scene, 0.0, 1.0), clamp(intensity, 0.0, 1.0));
}
