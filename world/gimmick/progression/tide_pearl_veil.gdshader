shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = smoothstep(0.1, 0.75, length((UV - 0.5) * vec2(1.2, 1.0)));
	COLOR = vec4(0.015, 0.065, 0.08, strength * (0.12 + edge * 0.52));
}
