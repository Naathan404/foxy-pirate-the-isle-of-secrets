shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// The strike itself on an upright quad that turns around its vertical axis to face the camera.
// look 0 = a jagged lightning bolt from the sky with a few short forks;
// look 1 = a slag geyser: a flickering column of fire that narrows as it rises;
// look 2 = a sea geyser: the same column, read as water through its colours.

uniform vec4 core_color : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.42, 0.7, 1.0, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform int look = 0;

float hash11(float p) {
	return fract(sin(p * 127.1 + seed * 3.7) * 43758.5453);
}

float noise1(float x) {
	float cell = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash11(cell), hash11(cell + 1.0), f);
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

void vertex() {
	// Cylindrical billboard: keep the world up axis, face the camera horizontally.
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 to_camera = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(up, to_camera));
	vec3 front = cross(side, up);
	float height = length(MODEL_MATRIX[1].xyz);
	float width = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(side * width, 0.0), vec4(up * height, 0.0), vec4(front, 0.0), MODEL_MATRIX[3]
	);
}

// Horizontal offset of the bolt's path at height v (0 bottom, 1 top), in UV units.
float bolt_path(float v, float salt) {
	float jag = (noise1(v * 9.0 + salt) - 0.5) * 0.28;
	jag += (noise1(v * 31.0 + salt * 2.0) - 0.5) * 0.08;
	// The bolt lands exactly on the strike point at the bottom.
	return jag * smoothstep(0.0, 0.12, v);
}

float lightning(vec2 uv) {
	float v = 1.0 - uv.y;
	float x = uv.x - 0.5;
	float d = abs(x - bolt_path(v, 0.0));
	float core = 1.0 - smoothstep(0.006, 0.02, d);
	float glow = exp(-d * 18.0) * 0.55;
	// Two short forks branching off the upper half.
	for (int i = 0; i < 2; i++) {
		float start = 0.45 + float(i) * 0.22;
		if (v > start) {
			float along = v - start;
			float dir = i == 0 ? 1.0 : -1.0;
			float fork_x = bolt_path(start, 0.0) + dir * along * 0.9
				+ (noise1(v * 23.0 + float(i) * 9.0) - 0.5) * 0.06;
			float reach = 1.0 - smoothstep(0.0, 0.18, along);
			float fd = abs(x - fork_x);
			core += (1.0 - smoothstep(0.004, 0.014, fd)) * reach * 0.7;
			glow += exp(-fd * 26.0) * reach * 0.3;
		}
	}
	float flicker = 0.75 + 0.25 * sin(TIME * 90.0 + seed);
	return clamp(core + glow, 0.0, 1.5) * flicker;
}

float ember_column(vec2 uv) {
	float v = 1.0 - uv.y;
	float x = abs(uv.x - 0.5) * 2.0;
	float width = mix(0.85, 0.15, pow(v, 0.8));
	float flames = noise2(vec2(uv.x * 6.0, v * 5.0 - TIME * 6.0));
	float body = 1.0 - smoothstep(width * 0.6, width, x + (flames - 0.5) * 0.35);
	return body * (1.0 - smoothstep(0.55, 1.0, v + (flames - 0.5) * 0.3));
}

void fragment() {
	float amount = look == 0 ? lightning(UV) : ember_column(UV);
	vec3 color = mix(glow_color.rgb, core_color.rgb, clamp(amount - 0.35, 0.0, 1.0));
	ALBEDO = color * amount * fade * 2.0;
	ALPHA = clamp(amount * fade, 0.0, 1.0);
}
