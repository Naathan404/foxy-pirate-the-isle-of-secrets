shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// One inked jet of a sea geyser on an upright quad that turns to the camera: a wobbling water
// column under a bulging foam crown. It is drawn in metres, so the ink line keeps one thickness
// whatever the quad's size. `grow` raises it, `collapse` sinks it and tears it into holes.

uniform vec4 body_color : source_color = vec4(0.24, 0.66, 0.84, 1.0);
uniform vec4 foam_color : source_color = vec4(0.94, 1.0, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.03, 0.17, 0.3, 1.0);
uniform vec2 size_meters = vec2(3.0, 5.4);
uniform float grow : hint_range(0.0, 1.5) = 0.0;
uniform float collapse : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 7.3) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

void vertex() {
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 to_camera = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(up, to_camera));
	vec3 front = cross(side, up);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(side * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(up * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(front, 0.0), MODEL_MATRIX[3]
	);
}

float smooth_union(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float blob(vec2 p, vec2 centre, float radius) {
	return length(p - centre) - radius;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size_meters.x, (1.0 - UV.y) * size_meters.y);
	float width = size_meters.x;
	float top = size_meters.y * 0.76 * grow * (1.0 - collapse * collapse * 0.7);
	float up = clamp(p.y / max(top, 0.01), 0.0, 1.0);
	float thin = 1.0 - collapse * 0.55;

	float sway = (noise2(vec2(p.y * 1.4 - TIME * 5.0, 3.0)) - 0.5) * width * 0.09 * up;
	float x = p.x - sway;
	// Flared foot, pinched waist, widening again under the crown.
	float half_width = width * thin
		* (0.13 + 0.15 * exp(-p.y * 2.6) + 0.06 * smoothstep(0.55, 1.0, up));
	half_width += (noise2(vec2(p.y * 3.2 - TIME * 11.0, sign(x) * 9.0)) - 0.5) * width * 0.09;
	float shape = max(abs(x) - half_width, p.y - top);

	// Crown: foam lobes that boil and droop outward as the jet gives out.
	float boil = sin(TIME * 17.0 + seed) * 0.025;
	float lobe = width * thin * min(grow, 1.0);
	float droop = collapse * width * 0.28;
	vec2 head = vec2(x, p.y);
	shape = smooth_union(shape, blob(head, vec2(0.0, top), lobe * (0.19 + boil)), 0.14);
	shape = smooth_union(shape,
		blob(head, vec2(-lobe * 0.21 - droop, top - width * 0.07 - droop), lobe * (0.13 - boil)), 0.12);
	shape = smooth_union(shape,
		blob(head, vec2(lobe * 0.22 + droop, top - width * 0.1 - droop), lobe * (0.12 + boil)), 0.12);
	shape = smooth_union(shape,
		blob(head, vec2(lobe * 0.08, top + width * 0.12 + boil), lobe * 0.09), 0.1);

	float aa = fwidth(shape) + 0.004;
	float inside = 1.0 - smoothstep(-aa, aa, shape);
	float inked = 1.0 - smoothstep(0.075 - aa, 0.075 + aa, shape);

	// Cel shading: dark flank on the right, bright streaks racing upward, foam on top.
	float flank = smoothstep(0.2, 0.28, x / max(half_width, 0.01) * 0.5);
	vec3 colour = mix(body_color.rgb, mix(body_color.rgb, ink_color.rgb, 0.4), flank);
	float flow = noise2(vec2(x * 6.5, p.y * 1.5 - TIME * 12.0));
	colour = mix(colour, mix(body_color.rgb, foam_color.rgb, 0.55), step(0.56, flow));
	float core = 1.0 - smoothstep(0.1, 0.16, abs(x + half_width * 0.35) + (flow - 0.5) * 0.16);
	colour = mix(colour, foam_color.rgb, core);
	float froth = noise2(vec2(x * 4.0 + seed, p.y * 4.0 - TIME * 6.0));
	float crown = smoothstep(-0.08, 0.04, p.y - (top - width * 0.16) + (froth - 0.5) * 0.6);
	vec3 foam = mix(foam_color.rgb, mix(foam_color.rgb, body_color.rgb, 0.45), step(0.62, froth));
	colour = mix(colour, foam, crown);
	// Foam piles up where the jet leaves the ground.
	float foot = 1.0 - smoothstep(0.22, 0.5, p.y + (froth - 0.5) * 0.5);
	colour = mix(colour, foam, foot);
	colour = mix(ink_color.rgb, colour, inside);

	float tear = noise2(p * 3.4 + vec2(seed, TIME * 5.0)) * 0.75
		+ noise2(p * 8.0 + vec2(-seed, TIME * 8.0)) * 0.25;
	float whole = step(collapse * 0.92 - 0.04, tear);
	ALBEDO = colour;
	ALPHA = inked * whole * smoothstep(0.0, 0.12, p.y) * step(0.001, grow)
		* (1.0 - smoothstep(0.86, 1.0, collapse));
}
