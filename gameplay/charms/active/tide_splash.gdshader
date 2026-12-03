shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A crown of water bursting up from the impact, on an upright quad that turns to the camera:
// rounded tongues with an inked edge that shoot up, spread and collapse into beads.

uniform vec4 body_color : source_color = vec4(0.1, 0.7, 0.95, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.02, 0.14, 0.34, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;

float hash(float p) {
	return fract(sin(p * 127.1 + seed * 7.3) * 43758.5453);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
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

float tongue_height(float u, float rise) {
	float height = 0.0;
	// Seven rounded jets fanning out from the foot, tallest in the middle.
	for (int i = 0; i < 7; i++) {
		float k = float(i) - 3.0;
		float centre = k * 0.27 + (hash(float(i)) - 0.5) * 0.12 + (u * u - 0.3) * 0.0;
		float width = 0.14 + hash(float(i) + 9.0) * 0.08;
		float reach = (1.0 - abs(k) * 0.17) * (0.62 + hash(float(i) + 4.0) * 0.38);
		float d = (u - centre) / width;
		height = max(height, reach * sqrt(max(0.0, 1.0 - d * d)) * rise);
	}
	// A solid mound of foam joins the jets at the bottom.
	return max(height, (1.0 - u * u) * 0.24 * rise);
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float v = 1.0 - UV.y;
	float rise = sin(clamp(progress * 1.2, 0.0, 1.0) * 2.25);
	float spread = 0.42 + progress * 0.58;
	// Jets lean outward as they climb.
	float u = x / spread / (1.0 + v * 0.45);
	float wobble = (noise1(v * 11.0 - progress * 9.0 + x * 3.0) - 0.5) * 0.07;
	float height = tongue_height(u + wobble, rise);
	float inside = 1.0 - smoothstep(height - 0.012, height + 0.004, v);
	inside *= step(0.012, height);
	float inked = (1.0 - smoothstep(height + 0.026, height + 0.042, v)) * step(0.012, height);
	// The sheet tears into holes as it falls.
	float tear = noise1(u * 17.0 + v * 13.0 - progress * 6.0)
		+ noise1(u * 31.0 - v * 23.0 + progress * 4.0);
	float torn = step(smoothstep(0.35, 1.0, progress) * 1.5, tear);
	float rim = smoothstep(height - 0.22, height - 0.06, v) * inside;
	float streak = step(0.72, noise1(u * 19.0 + 3.0)) * smoothstep(0.1, 0.5, v) * inside;
	float foot = (1.0 - smoothstep(0.02, 0.2, v)) * inside;

	// Loose beads thrown above the crown.
	vec2 cell = vec2(floor(u * 13.0), floor((v - rise * 0.22 + progress * progress * 0.5) * 17.0));
	vec2 local = vec2(fract(u * 13.0), fract((v - rise * 0.22 + progress * progress * 0.5) * 17.0)) - 0.5;
	float pick = step(0.9, hash(cell.x * 13.0 + cell.y * 71.0));
	float zone = step(height + 0.04, v) * step(v, height + 0.3) * step(abs(u), 0.95);
	float bead = (1.0 - smoothstep(0.2, 0.3, length(local))) * pick * zone;
	float bead_ink = (1.0 - smoothstep(0.34, 0.44, length(local))) * pick * zone;

	vec3 colour = mix(body_color.rgb, foam_color.rgb, clamp(rim + foot + streak * 0.8, 0.0, 1.0));
	colour = mix(ink_color.rgb, colour, clamp(inside + bead, 0.0, 1.0));
	// The foot melts into the ground instead of ending on a hard line.
	float ground = smoothstep(0.0, 0.07, v);
	ALBEDO = colour * 1.15;
	ALPHA = clamp(max(inked * torn, max(bead, bead_ink)), 0.0, 1.0) * ground
		* (1.0 - smoothstep(0.78, 1.0, progress));
}
