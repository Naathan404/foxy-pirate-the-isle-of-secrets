shader_type canvas_item;

// Darkens the edges of the world while the shotgun's broadside charges.

uniform float strength = 0.0;
uniform vec4 tint : source_color = vec4(0.09, 0.03, 0.05, 1.0);

void fragment() {
	float edge = smoothstep(0.12, 0.85, distance(UV, vec2(0.5)));
	COLOR = vec4(tint.rgb, strength * mix(0.45, 1.0, edge));
}
