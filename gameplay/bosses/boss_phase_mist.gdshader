shader_type canvas_item;
render_mode unshaded;

uniform vec4 mist_color : source_color = vec4(0.78, 0.60, 0.84, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 blend = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), blend.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), blend.x), blend.y);
}

void fragment() {
	vec2 p = UV * vec2(5.0, 3.0) + vec2(TIME * 0.16, -TIME * 0.09);
	float mist = noise(p) * 0.65 + noise(p * 2.1) * 0.35;
	float edge = smoothstep(0.0, 0.16, UV.x) * smoothstep(0.0, 0.16, 1.0 - UV.x);
	edge *= smoothstep(0.0, 0.25, UV.y) * smoothstep(0.0, 0.25, 1.0 - UV.y);
	COLOR = vec4(mist_color.rgb, smoothstep(0.24, 0.85, mist) * edge * 0.24);
}
