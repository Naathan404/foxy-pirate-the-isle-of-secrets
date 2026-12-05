shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ripple_color : source_color = vec4(0.66, 0.84, 0.82, 0.65);
uniform sampler2D water_mask : filter_nearest, repeat_disable;
uniform vec2 mask_origin_meters = vec2(0.0);
uniform vec2 mask_size_meters = vec2(1.0);
uniform mat4 water_from_world = mat4(1.0);

varying vec2 water_position;

void vertex() {
	water_position = (water_from_world * MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 mask_uv = (water_position - mask_origin_meters) / mask_size_meters;
	if (any(lessThan(mask_uv, vec2(0.0))) || any(greaterThanEqual(mask_uv, vec2(1.0)))) {
		discard;
	}
	float coverage = texture(water_mask, mask_uv).r;
	vec2 point = UV * 2.0 - vec2(1.0);
	float angle = atan(point.y, point.x);
	float distance_from_center = length(point) + sin(angle * 5.0 + progress) * 0.018;
	float radius = mix(0.16, 0.92, progress);
	float ring = 1.0 - smoothstep(0.025, 0.065, abs(distance_from_center - radius));
	ALBEDO = ripple_color.rgb;
	ALPHA = ring * pow(1.0 - progress, 1.4) * ripple_color.a * coverage;
}
