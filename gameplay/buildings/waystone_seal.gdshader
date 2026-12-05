shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float energy : hint_range(0.0, 1.0) = 0.0;
uniform vec4 turquoise : source_color = vec4(0.18, 0.93, 0.82, 1.0);
uniform vec4 brass : source_color = vec4(1.0, 0.67, 0.31, 1.0);

float stroke(float distance_to_line, float width) {
	return 1.0 - smoothstep(width, 2.0 * width, abs(distance_to_line));
}

void fragment() {
	vec2 point = (UV * 2.0 - 1.0);
	float radius = length(point) / mix(0.52, 1.0, energy);
	float heading = atan(point.y, point.x) + TIME * 0.28;
	float ticks = step(0.8, cos(heading * 24.0));
	float spokes = pow(max(0.0, cos(heading * 4.0)), 12.0);
	float compass = spokes * stroke(radius - 0.48, 0.17) * 0.8;
	float lettering = ticks * stroke(radius - 0.66, 0.035);
	float rim = stroke(radius - 0.76, 0.012) + stroke(radius - 0.59, 0.008);
	float ripple = stroke(radius - fract(TIME * 0.65 + 0.15), 0.027) * 0.45;
	float haze = exp(-radius * radius * 7.0) * 0.28;
	float opacity = (compass + lettering + rim + ripple + haze) * energy;
	ALBEDO = mix(turquoise.rgb, brass.rgb, clamp(lettering + compass, 0.0, 1.0));
	ALPHA = clamp(opacity, 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, length(point)));
}
