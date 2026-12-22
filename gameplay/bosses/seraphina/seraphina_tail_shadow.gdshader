shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 shadow_color : source_color = vec4(0.04, 0.05, 0.08, 0.48);
uniform int sample_count = 0;
// Each sample stores projected XZ, radius including the soft edge, and height fade.
uniform vec4 shadow_samples[37];

varying vec2 ground_position;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float coverage = 0.0;
	for (int i = 1; i < sample_count; i++) {
		vec4 start = shadow_samples[i - 1];
		vec4 end = shadow_samples[i];
		vec2 axis = end.xy - start.xy;
		vec2 offset = ground_position - start.xy;
		float along = clamp(dot(offset, axis) / max(dot(axis, axis), 0.0001), 0.0, 1.0);
		vec4 sample_point = mix(start, end, along);
		float distance_to_axis = length(offset - axis * along);
		float inner_radius = sample_point.z * mix(0.76, 0.27, sample_point.w);
		float edge = 1.0 - smoothstep(inner_radius, sample_point.z, distance_to_axis);
		float opacity = mix(1.0, 0.30, sample_point.w);
		// Composite once so stacked loops never darken the same ground twice.
		coverage = max(coverage, edge * opacity);
	}
	ALBEDO = shadow_color.rgb;
	ALPHA = coverage * shadow_color.a;
}
