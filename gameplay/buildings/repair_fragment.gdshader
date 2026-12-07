shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D artwork : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 source_region;
uniform vec4 restored_region;
uniform vec4 tint : source_color = vec4(1.0);
uniform float clock_seconds = 0.0;
uniform vec2 sprite_size;
uniform float lift_seconds;
uniform float lift_stagger_seconds;
uniform float assembly_seconds;
uniform float lift_height_meters;
uniform float spread_meters;
uniform bool unshaded = false;
uniform vec3 seam_color : source_color = vec3(1.0, 0.72, 0.3);

const float FLOAT_FREQUENCY = 2.4;
const float FLOAT_AMPLITUDE_METERS = 0.07;
const float TILT_RADIANS = 0.15;
const float MIN_FLOAT_SCALE = 0.91;
const float DEPTH_SPREAD_METERS = 0.25;
const float MIN_LIFT_RATIO = 0.8;
const float LIFT_VARIATION_RATIO = 0.4;

varying float reconstruction;
varying float seam_energy;

void vertex() {
	vec2 home = CUSTOM0.xy;
	float index = CUSTOM0.z;
	float join_start = CUSTOM0.w;
	float lift_start = index * lift_stagger_seconds;
	float lift = smoothstep(lift_start, lift_start + lift_seconds, clock_seconds);
	float joined = smoothstep(join_start, join_start + assembly_seconds, clock_seconds);
	float floating = lift * (1.0 - joined);
	float center_y = 0.5 - home.y / sprite_size.y;
	vec3 drift = vec3(
		home.x / sprite_size.x * spread_meters * 2.0,
		lift_height_meters * (MIN_LIFT_RATIO + center_y * LIFT_VARIATION_RATIO),
		sin(index) * DEPTH_SPREAD_METERS
	);
	float bob = sin(clock_seconds * FLOAT_FREQUENCY + index) * FLOAT_AMPLITUDE_METERS;
	float angle = sin(clock_seconds + index) * TILT_RADIANS * floating;
	vec2 local = (VERTEX.xy - home) * mix(1.0, MIN_FLOAT_SCALE, floating);
	float c = cos(angle);
	float s = sin(angle);
	VERTEX = vec3(home + vec2(c * local.x - s * local.y, s * local.x + c * local.y), 0.0);
	VERTEX += (drift + vec3(0.0, bob, 0.0)) * floating;
	reconstruction = smoothstep(lift_start + lift_seconds, join_start + assembly_seconds, clock_seconds);
	seam_energy = floating;
}

void fragment() {
	vec4 paint;
	if (reconstruction <= 0.0) {
		paint = texture(artwork, source_region.xy + UV * source_region.zw);
	} else if (reconstruction >= 1.0) {
		paint = texture(artwork, restored_region.xy + UV * restored_region.zw);
	} else {
		vec4 before = texture(artwork, source_region.xy + UV * source_region.zw);
		vec4 after = texture(artwork, restored_region.xy + UV * restored_region.zw);
		paint = mix(before, after, reconstruction);
	}
	paint *= tint;
	float edge = min(min(UV2.x, 1.0 - UV2.x), min(UV2.y, 1.0 - UV2.y));
	float seam = (1.0 - smoothstep(0.0, 0.055, edge)) * seam_energy;
	ALBEDO = unshaded ? vec3(0.0) : paint.rgb;
	EMISSION = (unshaded ? paint.rgb : vec3(0.0)) + seam_color * seam * 1.8;
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL = vec3(0.0, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
