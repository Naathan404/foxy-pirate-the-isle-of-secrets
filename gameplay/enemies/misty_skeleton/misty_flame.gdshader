shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A soul flame: pale core, bright body, dark licking edge and a soft halo.

uniform vec3 core_color : source_color = vec3(0.90, 1.0, 0.92);
uniform vec3 edge_color : source_color = vec3(0.34, 0.98, 0.74);
uniform vec3 outer_color : source_color = vec3(0.05, 0.62, 0.50);
uniform vec3 halo_color : source_color = vec3(0.22, 0.80, 0.62);
instance uniform float strength = 1.0;
instance uniform float seed = 0.0;
// 1 shows a wailing face in the fire.
instance uniform float face : hint_range(0.0, 1.0) = 0.0;
// 1 is the washed-out, see-through flame of a mirage.
instance uniform float paleness : hint_range(0.0, 1.0) = 0.0;
uniform vec3 pale_color : source_color = vec3(0.74, 0.90, 0.88);
uniform vec3 hollow_color : source_color = vec3(0.01, 0.13, 0.13);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Distance to a teardrop: round below, drawn to a flickering tip above.
float teardrop(vec2 at, float radius, float tip) {
	if (at.y < 0.0) {
		return length(at) - radius;
	}
	float width = clamp(1.0 - at.y / tip, 0.0, 1.0);
	return abs(at.x) - radius * pow(width, 0.8) + max(at.y - tip, 0.0) + 0.03 * (1.0 - width);
}

void fragment() {
	// y runs from -1 at the bottom to 1 at the top.
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float time = TIME + seed;
	float rise = clamp(at.y + 0.45, 0.0, 1.5);
	// Noise that climbs the flame tears its edge into licks; the root stays calm.
	float lick = noise(vec2(at.x * 4.0 + seed, at.y * 2.6 - time * 3.4)) - 0.5;
	// A slow writhe, stronger towards the tip, as if the fire were alive.
	float sway = sin(time * 3.1 - at.y * 4.2) * 0.17 * rise + lick * 0.42;
	vec2 body = vec2(at.x + sway * rise, at.y + 0.24);
	float flicker = sin(time * 9.0) * 0.05;
	float outer_edge = teardrop(body, 0.35, 0.98 + flicker);
	float inner_edge = teardrop(body + vec2(lick * 0.1, 0.02), 0.25, 0.66 - flicker);
	float core_edge = teardrop(body + vec2(0.0, 0.05), 0.145, 0.36 + flicker);
	float outer = 1.0 - smoothstep(-0.015, 0.02, outer_edge);
	float inner = 1.0 - smoothstep(-0.02, 0.03, inner_edge);
	float core = (1.0 - smoothstep(-0.03, 0.05, core_edge)) * (1.0 - 0.55 * face);
	float halo = pow(clamp(1.0 - length(at + vec2(0.0, 0.14)), 0.0, 1.0), 1.9) * 0.55;
	// The tip tears off into shreds that drift up.
	float shreds = noise(vec2(at.x * 5.0 - seed, at.y * 4.0 - time * 2.2));
	float torn = smoothstep(0.15, 0.95, at.y + 0.25);
	outer *= 1.0 - torn * smoothstep(0.42, 0.62, shreds);
	inner *= 1.0 - torn * smoothstep(0.50, 0.66, shreds);
	// Two slanted eye holes that blink now and then, and a mouth that opens and closes.
	vec2 look = body + vec2(0.03 * sin(time * 1.3), 0.02 * sin(time * 1.9));
	float blink = 1.0 - 0.85 * smoothstep(0.96, 1.0, sin(time * 1.7));
	vec2 eye = vec2(abs(look.x) - 0.115, look.y - 0.10);
	eye.y -= abs(look.x) * -0.35 + 0.04;
	float eyes = 1.0 - smoothstep(0.75, 1.1, length(eye / vec2(0.066, 0.088 * blink)));
	float wail = 0.07 + 0.035 * sin(time * 4.3);
	float mouth = 1.0 - smoothstep(0.75, 1.1, length((look - vec2(0.0, -0.13)) / vec2(0.058, wail)));
	float hollow = max(eyes, mouth) * face * inner;
	vec3 color = mix(halo_color, outer_color, outer);
	color = mix(color, edge_color, inner);
	color = mix(color, core_color, core);
	color = mix(color, hollow_color, hollow);
	color = mix(color, mix(color, pale_color, 0.62), paleness);
	ALBEDO = color * mix(0.75, 1.15, clamp(strength, 0.0, 1.0));
	float body_alpha = max(outer * 0.82, max(inner * 0.96, core));
	body_alpha *= 1.0 - 0.38 * paleness;
	ALPHA = clamp(max(body_alpha, halo) * min(strength, 1.0) + halo * max(strength - 1.0, 0.0),
			0.0, 1.0);
}
