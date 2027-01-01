shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Ghost light on the ground below a flame; a flat plane.

uniform vec3 color : source_color = vec3(0.16, 0.72, 0.52);
instance uniform float strength : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	float away = length(UV * 2.0 - 1.0);
	float light = pow(clamp(1.0 - away, 0.0, 1.0), 1.7);
	float flicker = 0.88 + 0.08 * sin(TIME * 9.0) + 0.04 * sin(TIME * 23.0);
	ALBEDO = color;
	ALPHA = clamp(light * strength * flicker, 0.0, 1.0);
}
