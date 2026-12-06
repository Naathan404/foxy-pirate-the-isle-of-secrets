// A short ground arrow with the target ring's bright line, halo and three moving highlights.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.16, 1.0);
uniform float core_emission = 3.0;
uniform float halo_emission = 0.75;
uniform float anim_fps = 15.0;
uniform float sweep_speed = 1.6;

float segment_distance(vec2 point, vec2 start, vec2 end) {
	vec2 segment = end - start;
	float progress = clamp(dot(point - start, segment) / dot(segment, segment), 0.0, 1.0);
	return length(point - start - segment * progress);
}

void fragment() {
	// The quad is twice as long as it is wide; these coordinates keep line widths round.
	vec2 point = vec2(UV.x, (UV.y - 0.5) * 0.5);
	float stepped_time = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;
	point.y += sin(point.x * 38.0 + stepped_time * 4.0) * 0.003;
	vec2 tip = vec2(0.91, 0.0);
	float distance_to_line = segment_distance(point, vec2(0.12, 0.0), tip);
	distance_to_line = min(distance_to_line, segment_distance(point, tip, vec2(0.73, 0.15)));
	distance_to_line = min(distance_to_line, segment_distance(point, tip, vec2(0.73, -0.15)));
	float core = 1.0 - smoothstep(0.008, 0.018, distance_to_line);
	float halo = exp(-distance_to_line / 0.045);
	float sweep_angle = (point.x - TIME * sweep_speed) * 6.283185 * 3.0;
	float sweep = pow(max(cos(sweep_angle), 0.0), 4.0) * core;
	float border = smoothstep(0.0, 0.07, min(UV.x, 1.0 - UV.x));
	border *= smoothstep(0.0, 0.09, min(UV.y, 1.0 - UV.y));
	ALBEDO = tint.rgb * (core * core_emission + halo * halo_emission + sweep);
	ALPHA = clamp(core + halo * 0.35 + sweep * 0.6, 0.0, 1.0) * tint.a * border;
}
