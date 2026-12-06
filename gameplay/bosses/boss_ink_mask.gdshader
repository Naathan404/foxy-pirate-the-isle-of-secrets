shader_type canvas_item;
render_mode unshaded;

// Retain the inventory brush silhouette while tinting its ink for health and resolve.
// `flash` whitens the ink for hit and stun feedback; `sheen_strength` sweeps a soft light
// across the screen, so it reads as one band whatever part of the bar is filled.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.0;
uniform float sheen_period_seconds = 2.8;
uniform float sheen_width = 0.035;

varying vec4 ink_color;

void vertex() {
	ink_color = COLOR;
}

void fragment() {
	float front = fract(TIME / sheen_period_seconds) * 1.6 - 0.3;
	float across = SCREEN_UV.x + SCREEN_UV.y * 0.3;
	float sheen = exp(-pow((across - front) / sheen_width, 2.0)) * sheen_strength;
	vec3 ink = mix(ink_color.rgb, vec3(1.0), clamp(flash + sheen, 0.0, 1.0));
	COLOR = vec4(ink, ink_color.a * texture(TEXTURE, UV).a);
}
