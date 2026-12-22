shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Light that sweeps outwards from the eyes. UV.x runs across the cone, UV.y away from the eyes.
uniform vec4 beam_color : source_color = vec4(1.0, 0.16, 0.14, 1.0);
uniform vec4 front_color : source_color = vec4(1.0, 0.78, 0.52, 1.0);
// How far the light has come, as a share of its reach.
uniform float front : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float strength : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	if (UV.y > front) {
		discard;
	}
	float rays = 0.70 + 0.18 * sin(UV.x * 46.0 + TIME * 3.0) + 0.12 * sin(UV.x * 113.0 - TIME * 5.0);
	float side = smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x);
	float edge = max(1.0 - smoothstep(0.0, 0.025, UV.x), 1.0 - smoothstep(0.0, 0.025, 1.0 - UV.x));
	// The light front is what hurts, so it is the brightest part.
	float head = smoothstep(front - 0.16, front, UV.y);
	float glow = rays * mix(0.62, 1.0, head) * side + edge * 0.8;
	ALBEDO = mix(beam_color.rgb, front_color.rgb, clamp(head * 0.85 + edge * 0.25, 0.0, 1.0));
	ALPHA = (1.0 - fade) * clamp(glow * strength, 0.0, 0.92);
}
