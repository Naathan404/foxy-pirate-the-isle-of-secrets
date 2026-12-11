shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// Eerie haunted halo & rotating cursed corona rendered behind Seraphina's upper torso and crown.
uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform vec4 core_color : source_color = vec4(0.54, 1.0, 0.34, 0.72);
uniform vec4 outer_color : source_color = vec4(0.16, 0.56, 0.24, 0.56);
uniform vec4 eclipse_color : source_color = vec4(0.03, 0.06, 0.05, 0.62);
uniform float halo_intensity : hint_range(0.0, 2.5) = 1.15;
uniform float spin_speed : hint_range(0.0, 2.0) = 0.24;
uniform vec2 billboard_offset = vec2(0.0);


void vertex() {
	VERTEX.xy += billboard_offset;
	vec4 view_center = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	// Nudge strictly behind Sprite3D's billboard plane in camera view space.
	view_center.z -= 0.28;
	vec3 sx = vec3(length(MODEL_MATRIX[0].xyz), 0.0, 0.0);
	vec3 sy = vec3(0.0, length(MODEL_MATRIX[1].xyz), 0.0);
	MODELVIEW_MATRIX = mat4(
		vec4(sx.x, 0.0, 0.0, 0.0),
		vec4(0.0, sy.y, 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		view_center
	);
}


void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r >= 0.99) {
		discard;
	}

	float angle = atan(p.y, p.x);
	vec2 polar_a = vec2(angle / TAU + TIME * spin_speed * 0.16, r * 0.55 - TIME * spin_speed * 0.22);
	vec2 polar_b = vec2(angle / TAU - TIME * spin_speed * 0.11, r * 0.85 - TIME * spin_speed * 0.14);
	float n_a = texture(noise_texture, polar_a).r;
	float n_b = texture(noise_texture, polar_b).r;
	float wisp = n_a * 0.62 + n_b * 0.38;

	// Heavy noise warp breaks up both the corona and outer edge into ragged, shapeless mist.
	float r_warped = r + (wisp - 0.5) * 0.44;
	float r_edge = r + (wisp - 0.5) * 0.34;
	float quad_guard = (1.0 - smoothstep(0.28, 0.86, r_edge)) * (1.0 - smoothstep(0.84, 0.99, r));

	// Soft dark eclipse behind her head & shoulders to make her silhouette pop ominously.
	float eclipse_mask = (1.0 - smoothstep(0.18, 0.62, r_warped)) * quad_guard * eclipse_color.a;

	// Wide, diffused haunted corona and irregular flaring wisps (no sharp ring edge).
	float rays = pow(
		clamp(0.5 + 0.5 * sin(angle * 5.0 + TIME * spin_speed * 1.9 + n_a * 4.2), 0.0, 1.0),
		1.8
	);
	float secondary_rays = pow(
		clamp(0.5 + 0.5 * cos(angle * 9.0 - TIME * spin_speed * 1.3 + n_b * 3.6), 0.0, 1.0),
		2.2
	);

	float corona_envelope = smoothstep(0.08, 0.34, r_warped)
		* (1.0 - smoothstep(0.38, 0.96, r_warped))
		* quad_guard;
	float outer_mist = corona_envelope * smoothstep(0.22, 0.80, wisp);
	float ray_glow = corona_envelope * (rays * 0.55 + secondary_rays * 0.45) * (0.45 + 0.55 * wisp);
	float soft_flare = exp(-pow(max(r_warped - 0.36, 0.0) / 0.34, 2.0)) * quad_guard * (0.55 + 0.45 * wisp);

	float pulse = 0.88 + 0.12 * sin(TIME * 2.2 - r * 3.8);
	float glow_alpha = clamp(
		(soft_flare * 0.44 + ray_glow * 0.40 + outer_mist * 0.46) * halo_intensity * pulse,
		0.0,
		0.72
	);

	float total_alpha = clamp(eclipse_mask + glow_alpha * (1.0 - eclipse_mask * 0.45), 0.0, 0.88);
	if (total_alpha < 0.008) {
		discard;
	}

	float core_mix = clamp(soft_flare * 0.7 + ray_glow * 0.5, 0.0, 1.0);
	vec3 glow_rgb = mix(outer_color.rgb, core_color.rgb, core_mix);
	vec3 final_rgb = mix(eclipse_color.rgb, glow_rgb, clamp(glow_alpha / max(total_alpha, 0.001), 0.0, 1.0));

	ALBEDO = final_rgb;
	EMISSION = glow_rgb * glow_alpha * 0.78;
	ALPHA = total_alpha;
}
