shader_type spatial;
// Darkness that follows the outline of rectangle-built ground. Drawn on a full-screen quad
// after the scene: it rebuilds each pixel's world position from depth and darkens it by its
// distance from the nearest floor rectangle, so the rim forest and the void sink smoothly
// into the dark whatever shape the island has.
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled,
	shadows_disabled, fog_disabled;

const int MAX_RECTS = 40;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec4 darkness_color : source_color = vec4(0.004, 0.009, 0.015, 1.0);
// World floor rectangles as (centre x, centre z, half width, half depth).
uniform vec4 rects[MAX_RECTS];
uniform int rect_count = 0;
// Metres beyond the ground edge where the dark begins, and how far until it is full.
uniform float start_meters = 0.4;
uniform float fade_meters = 10.0;
uniform float fade_curve : hint_range(0.2, 4.0) = 0.9;
uniform float max_darkness : hint_range(0.0, 1.0) = 1.0;
// Billboards lean away from the camera, so tall things are measured from their foot.
uniform float height_correction = 1.0;
// Uneven reach, so the edge of the dark never reads as a ruled line.
uniform float wobble_meters = 1.4;
uniform float wobble_world_size_meters = 7.0;
uniform float wobble_speed = 0.05;
// Low black mist that swallows the feet of everything standing past the ground, so backdrop
// art melts into the void instead of showing where it is cut off.
uniform vec4 mist_color : source_color = vec4(0.075, 0.062, 0.12, 1.0);
uniform float base_mist_height_meters = 2.8;
uniform float base_mist_wobble_meters = 0.9;
uniform float base_mist_strength : hint_range(0.0, 1.0) = 1.0;
// Distance past the ground edge over which the base mist builds up.
uniform float base_mist_inner_meters = -0.25;
uniform float base_mist_outer_meters = 0.9;
// Below the floor everything sinks into the void within this depth.
uniform float void_depth_meters = 0.8;
uniform float void_strength : hint_range(0.0, 1.0) = 0.97;
uniform float mist_world_size_meters = 4.5;
uniform float mist_speed = 0.09;

void vertex() {
	// Cover the whole screen whatever the camera does.
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	float near = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), local.x);
	float far = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), local.x);
	return mix(near, far, local.y);
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 view = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 world = view.xyz / view.w;
	vec2 ground = vec2(world.x, world.z + max(world.y, 0.0) * height_correction);

	float outside = 1e6;
	for (int index = 0; index < rect_count; index++) {
		vec2 gap = abs(ground - rects[index].xy) - rects[index].zw;
		float distance_to_rect = length(max(gap, vec2(0.0))) + min(max(gap.x, gap.y), 0.0);
		outside = min(outside, distance_to_rect);
	}
	vec2 drift = vec2(TIME * wobble_speed);
	float noise = value_noise(ground / wobble_world_size_meters + drift);
	float reach = outside + (noise - 0.5) * 2.0 * wobble_meters * step(0.0, outside);

	float t = smoothstep(start_meters, start_meters + fade_meters, reach);
	float dark = pow(t, fade_curve) * max_darkness;

	// Two drifting layers keep the mist's top edge soft and uneven.
	vec2 flow = vec2(TIME * mist_speed, -TIME * mist_speed * 0.6);
	float billow = value_noise(world.xz / mist_world_size_meters + flow);
	billow = mix(billow, value_noise(world.xz / (mist_world_size_meters * 0.43) - flow), 0.4);
	float top = base_mist_height_meters + (billow - 0.5) * 2.0 * base_mist_wobble_meters;
	float low = 1.0 - smoothstep(0.0, max(top, 0.1), world.y);
	float past = smoothstep(base_mist_inner_meters, base_mist_outer_meters, outside);
	// Only what rises above the floor counts here; the floor's own ragged rim stays visible.
	float risen = smoothstep(0.02, 0.2, world.y);
	float base_mist = sqrt(low) * past * mix(0.6 * past, 1.0, risen) * base_mist_strength;
	float sunk = (1.0 - smoothstep(-void_depth_meters, -0.05, world.y)) * void_strength;
	float fog = max(base_mist, sunk);

	float glow = fog * smoothstep(0.35, 0.85, billow) * (1.0 - dark);
	ALBEDO = mix(darkness_color.rgb, mist_color.rgb, glow);
	ALPHA = rect_count > 0 ? max(dark, fog) : 0.0;
}
