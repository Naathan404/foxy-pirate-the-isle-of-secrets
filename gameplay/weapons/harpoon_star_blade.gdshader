shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The wall of light a pass leaves standing along an edge. UV.x: metres along the edge,
// UV.y: 0 on the ground to 1 at the crest.

uniform vec4 glow_color : source_color = vec4(1.0, 0.55, 0.04, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.72, 1.0);
uniform float length_meters = 8.0;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 3.0) = 1.0;
uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 91.7 + seed * 13.1) * 43758.5453);
}

float soft_noise(float x) {
	return mix(hash(floor(x)), hash(floor(x) + 1.0), smoothstep(0.0, 1.0, fract(x)));
}

void fragment() {
	float along = UV.x;
	float head = reveal * length_meters;
	if (along > head) {
		discard;
	}
	float height = UV.y;
	float flow = along * 1.7 - TIME * 9.0;
	float ragged = soft_noise(flow) * 0.28 + soft_noise(flow * 3.1) * 0.14;
	// A sharp arched crest, highest just behind the blade.
	float behind = head - along;
	float swell = mix(0.55, 1.0, exp(-behind * 0.45) * step(reveal, 0.999));
	float top = (0.55 + ragged) * swell + 0.05;
	float crest = exp(-pow((height - top) * 15.0, 2.0));
	float body = (1.0 - smoothstep(0.0, top, height)) * 0.34 + 0.08 * step(height, top);
	float streak = pow(soft_noise(height * 17.0 + hash(floor(flow * 0.5)) * 9.0), 3.0)
			* step(height, top) * 0.55;
	float leading = exp(-behind * 2.6) * step(reveal, 0.999) * step(height, top + 0.1);
	float ends = smoothstep(0.0, 0.5, along) * smoothstep(0.0, 0.5, length_meters - along);
	float energy = (crest + body + streak + leading * 0.8) * mix(0.25, 1.0, ends);
	ALBEDO = mix(glow_color.rgb, core_color.rgb, clamp(crest + leading * 0.7, 0.0, 1.0)) * 1.6;
	ALPHA = clamp(energy * intensity, 0.0, 1.0) * glow_color.a;
}
