shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float radius = length((UV - 0.5) * 2.0);
	float pool = pow(max(0.0, 1.0 - radius), 2.5);
	float pulse = 0.92 + sin(TIME * 2.4) * 0.05 + sin(TIME * 5.1) * 0.03;
	ALBEDO = vec3(1.0, 0.4, 0.09);
	ALPHA = pool * (0.02 + intensity * 0.24) * pulse;
}
