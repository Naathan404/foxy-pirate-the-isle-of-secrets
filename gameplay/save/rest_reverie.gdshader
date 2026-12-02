shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.25, 1.0);
	float edge = smoothstep(0.15, 0.74, length(p));
	float breathe = 0.9 + sin(TIME * 1.5) * 0.1;
	COLOR = vec4(0.24, 0.105, 0.045, edge * 0.32 * breathe);
}
