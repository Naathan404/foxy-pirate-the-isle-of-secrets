shader_type canvas_item;
uniform float strength = 0.0;
uniform vec3 tint = vec3(0.06, 0.032, 0.05);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(1.15, 1.0);
	float edge = smoothstep(0.12, 0.78, length(p));
	COLOR = vec4(tint, strength * (0.26 + edge * 0.70));
}
