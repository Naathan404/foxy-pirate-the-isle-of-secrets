shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float opacity : hint_range(0.0, 1.0) = 0.28;

void fragment() {
	float radius = length((UV - 0.5) * 2.0);
	ALBEDO = vec3(0.06, 0.055, 0.06);
	ALPHA = pow(max(0.0, 1.0 - radius), 1.5) * opacity;
}
