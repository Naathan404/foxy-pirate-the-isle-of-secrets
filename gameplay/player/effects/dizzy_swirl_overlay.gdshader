shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 wave_color : source_color = vec4(0.68, 0.24, 0.96, 1.0);
uniform vec4 glow_color : source_color = vec4(0.95, 0.58, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float screen_aspect = 1.7778;
uniform float phase_seed = 0.0;

void fragment() {
	if (intensity <= 0.002) {
		discard;
	}

	vec2 uv = SCREEN_UV;
	vec2 centered = (uv - vec2(0.5)) * vec2(screen_aspect, 1.0);
	float dist = length(centered);
	float t = TIME + phase_seed;

	// Smooth rolling optical waves (no CRT scanlines, no noise grain, no vortex swirl).
	float wave_a = sin(uv.y * 9.5 + sin(uv.x * 3.8 + t * 1.4) * 1.3 - t * 3.2);
	float wave_b = cos(uv.y * 5.8 - uv.x * 2.4 + t * 2.1);
	float wave_field = 0.5 + 0.5 * (wave_a * 0.65 + wave_b * 0.35);
	float wave_glow_band = smoothstep(0.45, 0.98, wave_field);

	// Smooth dizzy lens swim / vertigo sway + soft radial breathing distortion.
	float swim_angle = t * 1.65;
	vec2 vertigo_sway = vec2(sin(swim_angle), cos(swim_angle * 0.78)) * 0.0095;
	vec2 wave_refract = vec2(
		wave_a * 0.009 + wave_b * 0.0045,
		wave_b * 0.0065 - wave_a * 0.0035
	);
	vec2 radial_dir = dist > 0.001 ? centered / dist : vec2(0.0);
	float radial_breath = sin(t * 2.4) * 0.008 * smoothstep(0.08, 0.95, dist);
	vec2 uv_swam = clamp(
		uv + (vertigo_sway + wave_refract + radial_dir * radial_breath) * intensity,
		vec2(0.003),
		vec2(0.997)
	);

	// Astigmatism: directional optical blur streaks + drifting double-vision ghosting.
	float astigm_angle = 0.48 + sin(t * 1.05) * 0.28;
	vec2 smear_axis = vec2(cos(astigm_angle) / max(screen_aspect, 0.5), sin(astigm_angle));
	vec2 ortho_axis = vec2(-sin(astigm_angle) / max(screen_aspect, 0.5), cos(astigm_angle));

	float streak_span = intensity * mix(0.015, 0.028, 0.45 + 0.55 * wave_glow_band);
	vec3 s_n2 = texture(
		screen_texture, clamp(uv_swam - smear_axis * streak_span, vec2(0.003), vec2(0.997))
	).rgb;
	vec3 s_n1 = texture(
		screen_texture, clamp(uv_swam - smear_axis * (streak_span * 0.5), vec2(0.003), vec2(0.997))
	).rgb;
	vec3 s_0 = texture(screen_texture, uv_swam).rgb;
	vec3 s_p1 = texture(
		screen_texture, clamp(uv_swam + smear_axis * (streak_span * 0.5), vec2(0.003), vec2(0.997))
	).rgb;
	vec3 s_p2 = texture(
		screen_texture, clamp(uv_swam + smear_axis * streak_span, vec2(0.003), vec2(0.997))
	).rgb;
	vec3 streak_blur = s_0 * 0.30 + (s_n1 + s_p1) * 0.22 + (s_n2 + s_p2) * 0.13;

	// Second eye drifting out of focus: smooth blurred ghosted double image.
	vec2 drift_offset = (
		ortho_axis * (0.014 + 0.007 * sin(t * 2.1))
		+ vec2(sin(t * 1.55) * 0.010, cos(t * 1.2) * 0.007)
	) * intensity;
	vec2 uv_ghost = clamp(uv_swam + drift_offset, vec2(0.003), vec2(0.997));
	vec3 ghost_center = texture(screen_texture, uv_ghost).rgb;
	vec3 ghost_a = texture(
		screen_texture, clamp(uv_ghost + smear_axis * (streak_span * 0.42), vec2(0.003), vec2(0.997))
	).rgb;
	vec3 ghost_b = texture(
		screen_texture, clamp(uv_ghost - smear_axis * (streak_span * 0.42), vec2(0.003), vec2(0.997))
	).rgb;
	vec3 double_image = ghost_center * 0.44 + (ghost_a + ghost_b) * 0.28;

	vec3 vision_mix = mix(streak_blur, double_image, 0.42 * intensity);

	// Soft optical chromatic dispersion along the astigmatic smear axis (no harsh glitch).
	vec2 prism_shift = smear_axis * (0.0075 * intensity) + ortho_axis * (0.0035 * intensity);
	float r_prism = texture(
		screen_texture, clamp(uv_swam + prism_shift, vec2(0.003), vec2(0.997))
	).r;
	float b_prism = texture(
		screen_texture, clamp(uv_swam - prism_shift, vec2(0.003), vec2(0.997))
	).b;
	vec3 optical = mix(vision_mix, vec3(r_prism, vision_mix.g, b_prism), 0.45 * intensity);

	// Astigmatic bloom / light streaks + smooth traveling glow waves.
	float luma = dot(optical, vec3(0.299, 0.587, 0.114));
	float highlight_flare = smoothstep(0.46, 0.95, luma);
	float focus_edge = smoothstep(0.18, 0.95, dist);
	vec3 wave_light = mix(
		wave_color.rgb, glow_color.rgb, 0.55 * wave_glow_band + 0.45 * highlight_flare
	);
	float wave_pulse = 0.88 + 0.12 * sin(t * 3.8);

	vec3 tinted = mix(optical, optical * mix(vec3(1.0), wave_color.rgb * 1.15, 0.28), intensity);
	tinted += wave_light * (
		(wave_glow_band * mix(0.08, 0.22, focus_edge) + highlight_flare * 0.14 + focus_edge * 0.11)
		* intensity
		* wave_pulse
	);

	COLOR = vec4(clamp(tinted, 0.0, 1.0), clamp(intensity, 0.0, 1.0));
}
