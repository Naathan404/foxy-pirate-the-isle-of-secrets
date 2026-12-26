shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
// Shared with the light and the flames. 1 = steady.
uniform float flicker = 1.0;
uniform float ember_strength = 0.02;
uniform float burning_strength = 0.42;

void fragment() {
	float radius = length((UV - 0.5) * 2.0);
	// The edge of the pool breathes with the flames instead of only getting brighter.
	float pool = pow(max(0.0, 1.0 - radius / clamp(0.82 + 0.18 * flicker, 0.5, 1.0)), 2.2);
	ALBEDO = mix(vec3(1.0, 0.34, 0.07), vec3(1.0, 0.6, 0.22), pool);
	ALPHA = pool * mix(ember_strength, burning_strength, intensity) * flicker;
}
