shader_type canvas_item;
// The living sea under the world map: depth gradient, drifting swells, glinting caustics,
// faint chart lines and cloud shadows, inside a rounded frame. It follows the map's pan and
// zoom so the islands feel anchored to the water.

uniform vec2 rect_size = vec2(1200.0, 500.0);
uniform vec2 view_offset = vec2(0.0);
uniform float view_scale = 1.0;
uniform float corner_pixels = 18.0;

uniform vec4 deep_color : source_color = vec4(0.035, 0.075, 0.11, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.07, 0.19, 0.23, 1.0);
uniform vec4 tint_color : source_color = vec4(0.27, 0.74, 0.7, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.12;
uniform vec4 wave_color : source_color = vec4(0.55, 0.85, 0.86, 1.0);
uniform vec4 chart_line_color : source_color = vec4(0.93, 0.82, 0.62, 1.0);
uniform float chart_spacing_pixels = 120.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise2(p) * 0.6 + noise2(p * 2.3 + 11.0) * 0.28 + noise2(p * 5.1 + 3.0) * 0.12;
}

void fragment() {
	vec2 pixel = UV * rect_size;
	vec2 world = (pixel - view_offset) / view_scale;
	vec2 centred = UV - 0.5;

	float depth = fbm(world / 230.0 + vec2(TIME * 0.012, -TIME * 0.008));
	vec3 color = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.3, 0.75, depth));
	color = mix(color, tint_color.rgb, tint_strength * (1.0 - length(centred) * 1.3));

	// Caustic net: where two drifting noise fields cross.
	float a = fbm(world / 74.0 + vec2(TIME * 0.09, TIME * 0.035));
	float b = fbm(world / 61.0 - vec2(TIME * 0.06, -TIME * 0.075));
	float net = pow(1.0 - clamp(abs(a - b) * 5.5, 0.0, 1.0), 6.0);
	color += wave_color.rgb * net * 0.065;

	// Short swell strokes, like the waves inked on an old chart.
	vec2 swell_grid = world / vec2(86.0, 46.0);
	swell_grid.x += mod(floor(swell_grid.y), 2.0) * 0.5;
	vec2 id = floor(swell_grid);
	vec2 local = fract(swell_grid) - 0.5;
	float seed = hash21(id);
	local.x += sin(TIME * 0.7 + seed * 6.28) * 0.09;
	float arc = local.y + cos(local.x * 9.0) * 0.075;
	float stroke = (1.0 - smoothstep(0.015, 0.05, abs(arc)))
		* (1.0 - smoothstep(0.16, 0.3, abs(local.x)));
	float breathe = 0.5 + 0.5 * sin(TIME * 1.1 + seed * 12.0);
	color += wave_color.rgb * stroke * step(0.62, seed) * breathe * 0.2;

	// Latitude and longitude lines, dashed.
	vec2 line = abs(fract(world / chart_spacing_pixels) - 0.5) * chart_spacing_pixels;
	float dash_x = step(0.45, fract(world.y / 14.0));
	float dash_y = step(0.45, fract(world.x / 14.0));
	float chart = max((1.0 - smoothstep(0.0, 1.2, line.x)) * dash_x,
		(1.0 - smoothstep(0.0, 1.2, line.y)) * dash_y);
	color = mix(color, chart_line_color.rgb, chart * 0.07);

	float cloud = smoothstep(0.52, 0.8, fbm(world / 340.0 + vec2(TIME * 0.025, 0.0)));
	color *= 1.0 - cloud * 0.22;
	color *= 1.0 - smoothstep(0.32, 0.78, length(centred * vec2(0.95, 1.1))) * 0.55;

	vec2 corner = abs(pixel - rect_size * 0.5) - (rect_size * 0.5 - corner_pixels);
	float edge = length(max(corner, 0.0)) - corner_pixels;
	COLOR = vec4(color, (1.0 - smoothstep(-1.0, 0.5, edge)) * COLOR.a);
}
