shader_type canvas_item;
render_mode unshaded;

// Drains the world into a cold, dim grey while time is slowed. Foxy keeps their colours
// inside a soft ellipse, and so does anything as bright as the golden lightning.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cold_tint : source_color = vec3(0.62, 0.72, 0.9);
uniform float dim : hint_range(0.0, 1.0) = 0.78;
// Foxy on screen, in UV, with the half size of the colour they keep.
uniform vec2 focus = vec2(0.5, 0.5);
uniform vec2 focus_radius = vec2(0.055, 0.12);

void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	vec3 drained = mix(color, vec3(grey) * cold_tint, 0.88) * dim;

	float keep_foxy = 1.0 - smoothstep(0.75, 1.25, length((SCREEN_UV - focus) / focus_radius));
	// Bright, warm pixels are the skill's light.
	float warmth = smoothstep(0.12, 0.3, color.r - color.b);
	float keep_gold = smoothstep(0.82, 0.96, max(color.r, color.g)) * max(warmth,
			smoothstep(0.9, 0.99, grey));
	float keep = clamp(max(keep_foxy, keep_gold), 0.0, 1.0);

	vec2 p = SCREEN_UV - vec2(0.5);
	float vignette = 1.0 - smoothstep(0.35, 0.85, length(p)) * 0.45;
	vec3 slowed = mix(drained * vignette, color, keep);
	COLOR = vec4(mix(color, slowed, amount), 1.0);
}
