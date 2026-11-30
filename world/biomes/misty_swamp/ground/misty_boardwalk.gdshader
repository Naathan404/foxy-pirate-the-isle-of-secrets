shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform sampler2D plank_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform bool horizontal_path = false;
uniform vec2 plank_uv_min = vec2(0.0);
uniform vec2 plank_uv_max = vec2(1.0);
uniform float alpha_cutoff : hint_range(0.0, 1.0) = 0.5;
uniform sampler2D cloud_noise : filter_linear, repeat_enable;
uniform float cloud_shadow_strength : hint_range(0.0, 1.0) = 0.25;
uniform float cloud_world_size_meters = 48.0;
uniform vec2 cloud_velocity_meters_per_second = vec2(0.9, 0.35);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.45;
uniform float cloud_softness : hint_range(0.01, 0.5) = 0.18;

varying vec2 world_xz;
varying float sun_visibility;


void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}


void fragment() {
	vec2 plank_uv = horizontal_path ? vec2(UV.y, 1.0 - UV.x) : UV;
	// Recover the plane's world dimensions so short paths show fewer full-sized boards.
	float across_meters = horizontal_path ? world_xz.y : world_xz.x;
	float along_meters = horizontal_path ? world_xz.x : world_xz.y;
	float across_meters_per_uv = length(vec2(dFdx(across_meters), dFdy(across_meters)))
		/ length(vec2(dFdx(plank_uv.x), dFdy(plank_uv.x)));
	float along_meters_per_uv = length(vec2(dFdx(along_meters), dFdy(along_meters)))
		/ length(vec2(dFdx(plank_uv.y), dFdy(plank_uv.y)));
	vec2 source_pixels = vec2(textureSize(plank_texture, 0));
	vec2 source_span = plank_uv_max - plank_uv_min;
	float along_uv_span = source_span.x * source_pixels.x / source_pixels.y
		* along_meters_per_uv / across_meters_per_uv;
	plank_uv = vec2(
		mix(plank_uv_min.x, plank_uv_max.x, plank_uv.x),
		(plank_uv_min.y + plank_uv_max.y) * 0.5
			+ (plank_uv.y - 0.5) * min(along_uv_span, source_span.y)
	);
	vec4 plank = texture(plank_texture, plank_uv);
	ALBEDO = plank.rgb;
	ALPHA = plank.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cutoff;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;

	vec2 cloud_uv = (world_xz - TIME * cloud_velocity_meters_per_second)
		/ cloud_world_size_meters;
	float density = texture(cloud_noise, cloud_uv).r;
	float threshold = 1.0 - cloud_coverage;
	float cloud = smoothstep(threshold - cloud_softness, threshold + cloud_softness, density);
	sun_visibility = 1.0 - cloud * cloud_shadow_strength;
}


void light() {
	float visibility = LIGHT_IS_DIRECTIONAL ? sun_visibility : 1.0;
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI
		* visibility;
}
