shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

// An eye above Foxy. Open: the gaze will catch Foxy. Closed: Foxy has turned away and is safe.
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform vec4 danger_color : source_color = vec4(1.0, 0.25, 0.18, 1.0);
uniform vec4 safe_color : source_color = vec4(0.80, 1.0, 0.86, 1.0);
uniform vec4 ink_color : source_color = vec4(0.05, 0.03, 0.03, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]
	);
}

const float CLOSED_BELOW = 0.30;

float segment(vec2 p, vec2 from, vec2 to) {
	vec2 along = to - from;
	return length(p - from - along * clamp(dot(p - from, along) / dot(along, along), 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.5, 1.0);
	vec3 color;
	float shape;
	if (open < CLOSED_BELOW) {
		// The lowered lid with three lashes.
		float x = clamp(p.x, -1.0, 1.0);
		float line = length(p - vec2(x, 0.34 * (1.0 - x * x) - 0.12));
		line = min(line, segment(p, vec2(0.0, 0.22), vec2(0.0, 0.62)));
		line = min(line, segment(p, vec2(-0.55, 0.12), vec2(-0.80, 0.48)));
		line = min(line, segment(p, vec2(0.55, 0.12), vec2(0.80, 0.48)));
		color = mix(ink_color.rgb, safe_color.rgb, 1.0 - smoothstep(0.09, 0.12, line));
		shape = 1.0 - smoothstep(0.20, 0.23, line);
	} else {
		float inside = (1.0 - p.x * p.x * 0.72) * 0.72 * open - abs(p.y);
		float iris = 1.0 - smoothstep(0.42, 0.46, length(p));
		float pupil = 1.0 - smoothstep(0.0, 0.05, length(p * vec2(3.4, 1.0)) - 0.36);
		color = mix(vec3(1.0, 0.90, 0.72), danger_color.rgb, iris);
		color = mix(color, ink_color.rgb, pupil);
		color = mix(ink_color.rgb, color, smoothstep(0.10, 0.13, inside));
		shape = smoothstep(0.0, 0.03, inside);
	}
	ALBEDO = color;
	ALPHA = shape;
}
