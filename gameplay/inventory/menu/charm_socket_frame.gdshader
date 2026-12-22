shader_type canvas_item;
// Recolors the painted socket frame while it is the selected socket. The brush texture stays:
// the cream rim and the red fill are told apart by their green channel.

uniform float selected : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.76, 0.28, 1.0);
uniform vec4 fill_color : source_color = vec4(0.36, 0.24, 0.5, 1.0);

const float RIM_GREEN_LOW = 0.3;
const float RIM_GREEN_HIGH = 0.75;
// Red of the painted fill, so its brush strokes shade the new color around 1.0.
const float FILL_RED = 0.5;

varying vec4 tint;

void vertex() {
	// Keeps the hover, drag and locked tints of the node and its parents.
	tint = COLOR;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	float rim = smoothstep(RIM_GREEN_LOW, RIM_GREEN_HIGH, paint.g);
	vec3 recolored = mix(fill_color.rgb * (paint.r / FILL_RED), rim_color.rgb * paint.r, rim);
	COLOR = vec4(mix(paint.rgb, recolored, selected), paint.a) * tint;
}
