shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 tint : source_color = vec4(1.0, 0.38, 0.12, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float rim = 1.0 - smoothstep(0.025, 0.055, abs(radius - 0.88));
	float broken = smoothstep(-0.2, 0.2, sin(angle * 12.0 + progress * 3.0));
	float inner = 1.0 - smoothstep(0.015, 0.035, abs(radius - 0.68));
	float fill = (1.0 - smoothstep(0.7, 0.88, radius)) * 0.08;
	float pulse = 0.7 + 0.3 * sin(progress * 25.1327);
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * 0.65;
	ALPHA = (rim * (0.55 + 0.45 * broken) + inner * 0.5 + fill) * pulse * opacity * tint.a;
}
