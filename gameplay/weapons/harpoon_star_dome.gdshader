shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

// The shock dome thrown up by the burst: bright at its silhouette, almost clear in the middle.

uniform vec4 glow_color : source_color = vec4(1.0, 0.62, 0.08, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.75, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.6);
	float bands = 0.75 + 0.25 * sin(UV.y * 60.0 - TIME * 26.0);
	ALBEDO = mix(glow_color.rgb, core_color.rgb, edge) * 1.5;
	ALPHA = clamp(edge * bands + 0.03, 0.0, 1.0) * opacity;
}
