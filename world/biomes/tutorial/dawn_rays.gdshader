shader_type canvas_item;
render_mode unshaded;

uniform vec4 sunlight : source_color = vec4(0.62, 0.77, 0.85, 1.0);
uniform float strength : hint_range(0.0, 0.3) = 0.025;

void fragment() {
	// A faint break in the overcast sky, underneath the HUD.
	float lane = UV.x + UV.y * 0.42;
	float drift = sin(TIME * 0.09) * 0.018;
	float beams = exp(-pow((lane - 0.78 - drift) / 0.035, 2.0));
	beams += exp(-pow((lane - 1.02 + drift) / 0.07, 2.0)) * 0.65;
	beams += exp(-pow((lane - 0.57 - drift) / 0.018, 2.0)) * 0.3;
	float fade = (1.0 - smoothstep(0.0, 1.0, UV.y)) * 0.8 + 0.2;
	float glow = exp(-length((UV - vec2(0.95, 0.0)) * vec2(1.2, 1.0)) * 4.5);
	COLOR = vec4(sunlight.rgb, (beams * fade + glow * 0.4) * strength);
}
