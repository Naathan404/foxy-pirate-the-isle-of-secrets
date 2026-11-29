shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec4 ring_color : source_color = vec4(0.58, 1.0, 0.84, 1.0);
uniform float ring_radius : hint_range(0.1, 0.48) = 0.36;
uniform float ring_width : hint_range(0.01, 0.25) = 0.085;
uniform float shimmer_speed : hint_range(0.0, 12.0) = 2.8;
uniform float inner_glow_strength : hint_range(0.0, 0.5) = 0.14;
uniform float opacity : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered);
	if (dist > 0.5) {
		discard;
	}
	float angle = atan(centered.y, centered.x);
	float band = abs(dist - ring_radius) / max(ring_width, 0.005);
	float ring_falloff = exp(-band * band * 2.2);
	float inner_disc = smoothstep(ring_radius, 0.0, dist) * inner_glow_strength;
	float shimmer = 0.78 + 0.22 * sin(angle * 3.0 + TIME * shimmer_speed);
	float secondary_wave = 0.85 + 0.15 * cos(angle * 5.0 - TIME * shimmer_speed * 1.4);
	float edge_mask = smoothstep(0.5, 0.40, dist);

	float alpha = (ring_falloff * shimmer * secondary_wave + inner_disc) * edge_mask * opacity;
	if (alpha < 0.008) {
		discard;
	}
	vec3 col = mix(ring_color.rgb, vec3(1.0), ring_falloff * 0.32);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
