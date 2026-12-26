shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://gameplay/bosses/seraphina/seraphina_body_shape.gdshaderinc"
#include "res://gameplay/bosses/seraphina/seraphina_crumble.gdshaderinc"

uniform vec4 body_color : source_color = vec4(0.24, 0.39, 0.29, 1.0);
uniform vec4 scale_edge_color : source_color = vec4(0.12, 0.23, 0.17, 1.0);
// The pale belly has wide plates across it instead of scales.
uniform vec4 belly_color : source_color = vec4(0.86, 0.87, 0.76, 1.0);
uniform vec4 belly_line_color : source_color = vec4(0.55, 0.60, 0.48, 1.0);
uniform float belly_edge : hint_range(-1.0, 1.0) = -0.12;
uniform float belly_softness : hint_range(0.0, 0.5) = 0.10;
// Broad rings across the back that warn of the venom.
uniform vec4 band_color : source_color = vec4(0.24, 0.39, 0.29, 1.0);
uniform float band_strength : hint_range(0.0, 1.0) = 0.0;
// The skin that is still worn beyond `morph`.
uniform vec4 previous_body_color : source_color = vec4(0.24, 0.39, 0.29, 1.0);
uniform vec4 previous_scale_edge_color : source_color = vec4(0.12, 0.23, 0.17, 1.0);
uniform vec4 previous_belly_color : source_color = vec4(0.86, 0.87, 0.76, 1.0);
uniform vec4 previous_belly_line_color : source_color = vec4(0.55, 0.60, 0.48, 1.0);
uniform vec4 previous_band_color : source_color = vec4(0.24, 0.39, 0.29, 1.0);
uniform float previous_band_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 previous_vein_color : source_color = vec4(0.24, 0.95, 0.40, 1.0);
uniform float previous_phase_glow_strength : hint_range(0.0, 3.0) = 0.0;
// The tunic throws a shadow on the skin right below its hem. Distance of the hem from the head.
uniform float hem_distance = -100.0;
uniform float hem_shadow_meters = 0.75;
uniform vec4 vein_color : source_color = vec4(0.24, 0.95, 0.40, 1.0);
uniform float shadow_contrast : hint_range(0.8, 2.0) = 1.15;
uniform float phase_glow_strength : hint_range(0.0, 3.0) = 0.0;
uniform float pulse_speed : hint_range(0.5, 8.0) = 2.6;
uniform float guard_sheen : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.025, 0.035, 0.025, 1.0);
uniform float rim_width : hint_range(0.0, 1.0) = 0.20;
uniform int crossing_segment_count = 0;
uniform vec4 crossing_start[24];
uniform vec4 crossing_end[24];
uniform float crossing_line_width : hint_range(0.0, 0.15) = 0.045;
// Rings that touch darken each other in the groove, so every ring of the coil can be read.
uniform float contact_shade_width : hint_range(0.0, 1.5) = 0.70;
uniform float contact_shade_strength : hint_range(0.0, 1.0) = 0.60;
uniform float crossing_neighbor_exclusion : hint_range(0.0, 0.5) = 0.15;

varying vec3 tail_world_position;

void vertex() {
	VERTEX += body_offset(NORMAL, UV.y, UV2.x, UV2.y);
	tail_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float burn = crumble_burn(UV, UV2.x);
	if (burn > 0.0) {
		discard;
	}
	float row = floor(UV.y * 3.5);
	vec2 cell = fract(vec2(UV.x * 12.0 + mod(row, 2.0) * 0.5, UV.y * 3.5));
	vec2 centered = abs(cell - vec2(0.5));
	float scale_shape = centered.x * 1.05 + centered.y * 0.65;
	float scale_edge = smoothstep(0.43, 0.49, scale_shape);
	float renewed = renewed_share(UV2.x);
	// The bands are widest on the back and run out in points towards the belly.
	float band_center = abs(fract(UV.y / 3.4) - 0.5) * 3.4;
	float band_width = mix(0.10, 0.62, smoothstep(-0.25, 0.9, UV2.y));
	float band = (1.0 - smoothstep(band_width - 0.05, band_width, band_center))
		* mix(previous_band_strength, band_strength, renewed);
	vec3 skin = mix(previous_body_color.rgb, body_color.rgb, renewed);
	vec3 band_skin = mix(previous_band_color.rgb, band_color.rgb, renewed);
	vec3 seam = mix(previous_scale_edge_color.rgb, scale_edge_color.rgb, renewed);
	vec3 base = mix(mix(skin, band_skin, band), mix(seam, band_skin * 0.45, band), scale_edge);
	// UV2.y is 1 on the back, 0 on the sides and -1 under the belly.
	float belly = 1.0 - smoothstep(belly_edge - belly_softness, belly_edge, UV2.y - scale_edge * 0.05);
	float plate = abs(fract(UV.y * 2.6) - 0.5) * 2.0;
	vec3 belly_base = mix(
		mix(previous_belly_color.rgb, belly_color.rgb, renewed),
		mix(previous_belly_line_color.rgb, belly_line_color.rgb, renewed),
		smoothstep(0.80, 0.92, plate)
	);
	base = mix(base, belly_base, belly);
	base = pow(max(base, vec3(0.0)), vec3(shadow_contrast));
	base *= mix(0.45, 1.0, smoothstep(0.0, hem_shadow_meters, UV.y - hem_distance));
	float pulse = 0.5 + 0.5 * sin(UV.y * 2.0 - TIME * pulse_speed);
	vec3 vein = mix(previous_vein_color.rgb * previous_phase_glow_strength,
		vein_color.rgb * phase_glow_strength, renewed);
	vec3 phase_color = vein * scale_edge * (1.0 - belly) * pulse * 0.3;
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float outline = 1.0 - smoothstep(rim_width * 0.65, rim_width, facing);
	float contact = 0.0;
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
		contact = max(contact, 1.0 - smoothstep(0.0, contact_shade_width, distance_to_skin));
	}
	base *= 1.0 - contact * contact_shade_strength;
	vec3 guard_tint = vec3(0.55, 0.72, 0.65) * (1.0 - facing) * guard_sheen * 0.65;
	vec3 shaded = mix(base + phase_color + guard_tint, outline_color.rgb, outline);
	ALBEDO = crumble_tint(shaded, UV2.x, burn);
}
