shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 body_color : source_color = vec4(0.24, 0.39, 0.29, 1.0);
uniform vec4 scale_edge_color : source_color = vec4(0.12, 0.23, 0.17, 1.0);
uniform vec4 corrupt_tint : source_color = vec4(1.0);
uniform vec4 vein_color : source_color = vec4(0.24, 0.95, 0.40, 1.0);
uniform float shadow_contrast : hint_range(0.8, 2.0) = 1.0;
uniform float phase_glow_strength : hint_range(0.0, 3.0) = 0.0;
uniform float pulse_speed : hint_range(0.5, 8.0) = 2.6;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.025, 0.035, 0.025, 1.0);
uniform float rim_width : hint_range(0.0, 1.0) = 0.20;
uniform int crossing_segment_count = 0;
uniform vec4 crossing_start[24];
uniform vec4 crossing_end[24];
uniform float crossing_line_width : hint_range(0.0, 0.15) = 0.045;
uniform float crossing_neighbor_exclusion : hint_range(0.0, 0.5) = 0.15;

varying vec3 tail_world_position;

void vertex() {
	tail_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float row = floor(UV.y * 3.5);
	vec2 cell = fract(vec2(UV.x * 12.0 + mod(row, 2.0) * 0.5, UV.y * 3.5));
	vec2 centered = abs(cell - vec2(0.5));
	float scale_shape = centered.x * 1.05 + centered.y * 0.65;
	float scale_edge = smoothstep(0.43, 0.49, scale_shape);
	vec3 base = mix(body_color.rgb, scale_edge_color.rgb, scale_edge);
	base = pow(max(base, vec3(0.0)), vec3(shadow_contrast)) * corrupt_tint.rgb;
	float pulse = 0.5 + 0.5 * sin(UV.y * 2.0 - TIME * pulse_speed);
	vec3 phase_color = vein_color.rgb * scale_edge * phase_glow_strength * pulse * 0.3;
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float outline = 1.0 - smoothstep(rim_width * 0.65, rim_width, facing);
	for (int i = 0; i < 24; i++) {
		if (i >= crossing_segment_count) {
			break;
		}
		vec4 start = crossing_start[i];
		vec4 end = crossing_end[i];
		vec3 axis = end.xyz - start.xyz;
		float along = clamp(dot(tail_world_position - start.xyz, axis) / max(dot(axis, axis), 0.0001), 0.0, 1.0);
		float other_progress = (float(i) + along) / float(crossing_segment_count);
		if (abs(UV2.x - other_progress) < crossing_neighbor_exclusion) {
			continue;
		}
		float other_radius = mix(start.w, end.w, along);
		float distance_to_skin = abs(length(tail_world_position - mix(start.xyz, end.xyz, along)) - other_radius);
		float edge = 1.0 - smoothstep(crossing_line_width, crossing_line_width * 1.5, distance_to_skin);
		outline = max(outline, edge);
	}
	vec3 shaded = mix(base + phase_color, outline_color.rgb, outline);
	ALBEDO = mix(shaded, vec3(1.0), hit_flash);
}
