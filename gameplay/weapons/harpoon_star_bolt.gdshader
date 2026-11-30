shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// A crackling bolt along a ribbon. UV.x: metres along the bolt, UV.y: 0..1 across it.

uniform vec4 glow_color : source_color = vec4(1.0, 0.58, 0.05, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.7, 1.0);
uniform float length_meters = 4.0;
// Share of the length drawn so far, from its start.
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.0, 3.0) = 1.0;
uniform float jag : hint_range(0.0, 1.0) = 0.45;
uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 91.7 + seed * 13.1) * 43758.5453);
}

float zigzag(float x) {
	return mix(hash(floor(x)), hash(floor(x) + 1.0), fract(x)) * 2.0 - 1.0;
}

void fragment() {
	float along = UV.x;
	float head = reveal * length_meters;
	if (along > head) {
		discard;
	}
	float across = UV.y * 2.0 - 1.0;
	// The path jumps a few times a second, which reads as electricity rather than a wave.
	float frame = floor(TIME * 22.0);
	float ends = smoothstep(0.0, 0.5, along) * smoothstep(0.0, 0.5, length_meters - along);
	float wander = (zigzag(along * 2.6 + frame * 7.3) * 0.7
			+ zigzag(along * 7.0 - frame * 3.7) * 0.3) * jag * ends;
	float distance_to_bolt = abs(across - wander);
	float core = exp(-distance_to_bolt * distance_to_bolt * 140.0);
	float glow = exp(-distance_to_bolt * 5.5) * 0.55;
	float straight = exp(-across * across * 30.0) * 0.35;
	float tip = exp(-(head - along) * 2.2) * step(reveal, 0.999);
	float taper = smoothstep(0.0, 0.35, along) * smoothstep(0.0, 0.35, length_meters - along);
	float edge = 1.0 - smoothstep(0.75, 1.0, abs(across));
	float energy = (core + glow + straight + tip * glow * 2.0) * mix(0.35, 1.0, taper) * edge;
	ALBEDO = mix(glow_color.rgb, core_color.rgb, clamp(core * 1.4, 0.0, 1.0)) * 1.8;
	ALPHA = clamp(energy * intensity, 0.0, 1.0) * glow_color.a;
}
