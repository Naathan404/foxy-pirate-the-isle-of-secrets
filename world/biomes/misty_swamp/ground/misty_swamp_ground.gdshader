shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

// The painted surface and footprint are independent, so changing art keeps the floor outline.
uniform sampler2D surface_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D footprint_texture : filter_linear_mipmap, repeat_disable;
// Crop the art to each room's footprint while preserving its world-space feature size.
uniform vec2 surface_uv_scale = vec2(1.0);
uniform float alpha_cutoff : hint_range(0.0, 1.0) = 0.5;
uniform vec4 edge_ink_color : source_color = vec4(0.16, 0.16, 0.13, 1.0);
uniform float edge_width_uv : hint_range(0.0, 0.02) = 0.004;
uniform float edge_ink_strength : hint_range(0.0, 1.0) = 0.8;

// Match the shared cloud motion while keeping point lights such as campfires unaffected.
uniform sampler2D cloud_noise : filter_linear, repeat_enable;
uniform float cloud_world_size_meters = 48.0;
uniform vec2 cloud_velocity_meters_per_second = vec2(0.9, 0.35);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.45;
uniform float cloud_softness : hint_range(0.01, 0.5) = 0.18;
uniform float cloud_shadow_strength : hint_range(0.0, 1.0) = 0.25;

varying vec2 world_xz;
varying float sun_visibility;


void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}


void fragment() {
	vec2 surface_uv = (UV - vec2(0.5)) * surface_uv_scale + vec2(0.5);
	// Reflect beyond the source image so enlarged corridors keep detail without clamped strips.
	surface_uv = vec2(1.0) - abs(mod(surface_uv, vec2(2.0)) - vec2(1.0));
	vec3 surface = texture(surface_texture, surface_uv).rgb;
	float footprint = texture(footprint_texture, UV).a;
	vec2 edge_offset = vec2(edge_width_uv) / surface_uv_scale;
	float inner_coverage = min(
		min(
			texture(footprint_texture, UV + vec2(edge_offset.x, 0.0)).a,
			texture(footprint_texture, UV - vec2(edge_offset.x, 0.0)).a
		),
		min(
			texture(footprint_texture, UV + vec2(0.0, edge_offset.y)).a,
			texture(footprint_texture, UV - vec2(0.0, edge_offset.y)).a
		)
	);
	float ink = (1.0 - smoothstep(0.15, 0.95, inner_coverage)) * edge_ink_strength;
	ALBEDO = mix(surface, edge_ink_color.rgb, ink);
	ALPHA = footprint;
	ALPHA_SCISSOR_THRESHOLD = alpha_cutoff;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;

	sun_visibility = 1.0;
	if (cloud_shadow_strength > 0.0) {
		vec2 cloud_uv = (world_xz - TIME * cloud_velocity_meters_per_second)
			/ cloud_world_size_meters;
		float density = texture(cloud_noise, cloud_uv).r;
		float threshold = 1.0 - cloud_coverage;
		float cloud = smoothstep(threshold - cloud_softness, threshold + cloud_softness, density);
		sun_visibility = 1.0 - cloud * cloud_shadow_strength;
	}
}


void light() {
	float visibility = LIGHT_IS_DIRECTIONAL ? sun_visibility : 1.0;
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI
		* visibility;
}
