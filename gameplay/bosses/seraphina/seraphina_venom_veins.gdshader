shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform bool use_billboard = true;
uniform float phase_glow_strength : hint_range(0.0, 3.0) = 0.38;
uniform vec4 vein_color : source_color = vec4(0.22, 0.85, 0.34, 1.0);
uniform float shadow_contrast : hint_range(0.8, 2.0) = 1.18;
uniform vec4 rim_color : source_color = vec4(0.16, 0.82, 0.32, 1.0);
uniform float rim_strength : hint_range(0.0, 2.5) = 0.45;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float submerge_ratio : hint_range(0.0, 1.0) = 0.0;
uniform vec4 corrupt_tint : source_color = vec4(0.86, 0.92, 0.86, 1.0);
uniform float pulse_speed : hint_range(0.5, 8.0) = 3.2;
// 1 = a dark shape in the mist: only two glowing eyes and the rim still show.
uniform float shroud : hint_range(0.0, 1.0) = 0.0;
// With shroud: 0 = unseen, then the eyes open, then the shape around them; 1 = all of it.
uniform float shroud_reveal : hint_range(0.0, 1.0) = 1.0;
// Where the eyes are on the texture: left eye in xy, right eye in zw.
uniform vec4 shroud_eyes = vec4(0.715, 0.307, 0.777, 0.303);
uniform vec4 shroud_eye_color : source_color = vec4(1.0, 0.86, 0.3, 1.0);
uniform float shroud_eye_radius : hint_range(0.005, 0.1) = 0.02;
uniform vec4 shroud_color : source_color = vec4(0.05, 0.09, 0.09, 1.0);


void vertex() {
	if (use_billboard) {
		vec3 scale_vec = vec3(
			length(MODEL_MATRIX[0].xyz),
			length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz)
		);
		vec3 right = vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]);
		vec3 up = vec3(0.0, 1.0, 0.0);
		vec3 forward = normalize(cross(right, up));
		right = normalize(cross(up, forward));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(right * scale_vec.x, 0.0),
			vec4(up * scale_vec.y, 0.0),
			vec4(forward * scale_vec.z, 0.0),
			MODEL_MATRIX[3]
		);
	}
}


void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	if (tex.a < 0.08) {
		discard;
	}

	float height_from_bottom = 1.0 - UV.y;
	if (submerge_ratio > 0.001 && height_from_bottom < submerge_ratio) {
		discard;
	}

	float waterline_band = smoothstep(submerge_ratio, submerge_ratio + 0.075, height_from_bottom);
	float waterline_glow = (1.0 - waterline_band) * step(0.001, submerge_ratio);

	float rim_step = 0.012;
	float neighbor_min = min(
		min(
			texture(albedo_texture, UV + vec2(rim_step, 0.0)).a,
			texture(albedo_texture, UV - vec2(rim_step, 0.0)).a
		),
		min(
			texture(albedo_texture, UV + vec2(0.0, rim_step)).a,
			texture(albedo_texture, UV - vec2(0.0, rim_step)).a
		)
	);
	float rim_factor = clamp((1.0 - neighbor_min) * tex.a * 1.4, 0.0, 1.0);
	float rim_pulse = 0.8 + 0.2 * sin(TIME * (pulse_speed * 0.85));

	float wave_a = sin(UV.x * 34.0 + UV.y * 18.0 + TIME * 1.4);
	float wave_b = cos(UV.x * 22.0 - UV.y * 29.0 - TIME * 1.1);
	float vein_pattern = smoothstep(0.76, 0.96, abs(wave_a * wave_b));
	float scale_mask = smoothstep(0.18, 0.65, tex.g - tex.r * 0.45 + 0.25);
	float pulse = 0.7 + 0.3 * sin(TIME * pulse_speed + UV.y * 6.0);

	vec3 base_rgb = pow(max(tex.rgb, vec3(0.0)), vec3(shadow_contrast)) * corrupt_tint.rgb;
	float eye_distance = min(distance(UV, shroud_eyes.xy), distance(UV, shroud_eyes.zw));
	float eye_mask = exp(-pow(eye_distance / shroud_eye_radius, 2.0));
	vec3 eye_rgb = shroud_eye_color.rgb * 1.8;
	base_rgb = mix(base_rgb, mix(shroud_color.rgb, eye_rgb, eye_mask), shroud);
	vec3 vein_emission = vein_color.rgb * vein_pattern * scale_mask * phase_glow_strength * pulse;
	vec3 rim_emission = rim_color.rgb * rim_factor * rim_strength * rim_pulse;
	vec3 waterline_rgb = vec3(0.32, 0.95, 0.62) * waterline_glow * 0.85;
	vec3 final_rgb = base_rgb + vein_emission + rim_emission + waterline_rgb;
	final_rgb = mix(final_rgb, vec3(1.0), hit_flash);

	ALBEDO = final_rgb;
	float revealed = mix(
		smoothstep(0.35, 1.0, shroud_reveal), smoothstep(0.0, 0.3, shroud_reveal), eye_mask
	);
	ALPHA = tex.a * mix(1.0, revealed, shroud);
}
