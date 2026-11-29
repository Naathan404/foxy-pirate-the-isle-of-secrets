shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform sampler2D plank_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float texture_world_size_meters = 2.4;
uniform bool horizontal_path = false;
uniform vec4 edge_color : source_color = vec4(0.16, 0.17, 0.14, 1.0);
uniform float edge_width_uv : hint_range(0.0, 0.1) = 0.025;
uniform float edge_ink_strength : hint_range(0.0, 1.0) = 0.8;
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
	// Boards run across the bridge; world mapping preserves their physical size in every base.
	vec2 plank_uv = horizontal_path ? world_xz.yx : world_xz;
	vec3 wood = texture(plank_texture, plank_uv / texture_world_size_meters).rgb;
	float to_edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float ink = 1.0 - smoothstep(0.0, edge_width_uv, to_edge);
	ALBEDO = mix(wood, edge_color.rgb, ink * edge_ink_strength);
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
