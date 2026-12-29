shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

// The painted surface and footprint are independent, so changing art keeps the floor outline.
uniform sampler2D surface_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D footprint_texture : filter_linear_mipmap, repeat_disable;
// Crop the art to each room's footprint while preserving its world-space feature size.
uniform vec2 surface_uv_scale = vec2(1.0);
uniform float alpha_cutoff : hint_range(0.0, 1.0) = 0.5;
uniform vec4 dry_ground_tint : source_color = vec4(1.0);
uniform vec4 edge_ink_color : source_color = vec4(0.16, 0.16, 0.13, 1.0);
uniform float edge_width_uv : hint_range(0.0, 0.02) = 0.004;
uniform float edge_ink_strength : hint_range(0.0, 1.0) = 0.8;

// Opt in per material. The original colour mask anchors the bank while water detail drifts.
uniform bool water_motion_enabled = false;
uniform vec2 water_flow_velocity_meters_per_second = vec2(0.12, 0.045);
uniform float water_wave_scale_meters : hint_range(0.5, 5.0) = 1.6;
uniform float water_distortion_uv : hint_range(0.0, 0.005) = 0.0012;
uniform float water_shore_fade_uv : hint_range(0.0, 0.02) = 0.004;
uniform float water_sheen_strength : hint_range(0.0, 0.3) = 0.12;
uniform vec4 water_sheen_color : source_color = vec4(0.55, 0.72, 0.70, 1.0);

// Match the shared cloud motion while keeping point lights such as campfires unaffected.
uniform sampler2D cloud_noise : filter_linear, repeat_enable;
uniform float cloud_world_size_meters = 48.0;
uniform vec2 cloud_velocity_meters_per_second = vec2(0.9, 0.35);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.45;
uniform float cloud_softness : hint_range(0.01, 0.5) = 0.18;
uniform float cloud_shadow_strength : hint_range(0.0, 1.0) = 0.25;

uniform vec4 furrow_plot_a = vec4(0.0);
uniform vec4 furrow_plot_b = vec4(0.0);
uniform vec4 furrow_earth_color : source_color = vec4(0.42, 0.25, 0.13, 1.0);
uniform vec4 furrow_ridge_color : source_color = vec4(0.70, 0.48, 0.25, 1.0);
varying vec2 world_xz;
varying float sun_visibility;


void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}


float water_coverage(vec3 colour) {
	// These wetland paintings use blue-green water and warm ochre ground.
	return smoothstep(0.007, 0.024, min(colour.g, colour.b) - colour.r);
}


vec3 animate_water(vec3 original, vec2 surface_uv) {
	float coverage = water_coverage(original);
	vec2 shore = vec2(water_shore_fade_uv);
	coverage *= min(
		min(
			water_coverage(texture(surface_texture, surface_uv + vec2(shore.x, 0.0)).rgb),
			water_coverage(texture(surface_texture, surface_uv - vec2(shore.x, 0.0)).rgb)
		),
		min(
			water_coverage(texture(surface_texture, surface_uv + vec2(0.0, shore.y)).rgb),
			water_coverage(texture(surface_texture, surface_uv - vec2(0.0, shore.y)).rgb)
		)
	);
	vec2 flow = (world_xz - TIME * water_flow_velocity_meters_per_second)
		/ water_wave_scale_meters;
	vec2 drift = vec2(
		sin(flow.y * 5.1 + sin(flow.x * 2.4)),
		cos(flow.x * 4.3 + sin(flow.y * 2.7))
	) * water_distortion_uv * coverage;
	vec3 shifted = texture(surface_texture, surface_uv + drift).rgb;
	float safe_coverage = coverage * water_coverage(shifted);
	vec3 surface = mix(original, shifted, safe_coverage);
	float ribbons = sin(flow.y * 6.2 + sin(flow.x * 2.8) * 1.6) * 0.5 + 0.5;
	float variation = sin(flow.x * 3.4 - flow.y * 2.1) * 0.5 + 0.5;
	float sheen = pow(ribbons, 10.0) * variation * water_sheen_strength * safe_coverage;
	return mix(surface, water_sheen_color.rgb, sheen);
}


float furrow_plot_coverage(vec4 plot, vec2 point) {
	vec2 edge_distance = plot.zw - abs(point - plot.xy);
	return smoothstep(0.0, 0.65, min(edge_distance.x, edge_distance.y));
}


vec3 paint_furrows(vec3 surface, vec2 point) {
	float grain = texture(cloud_noise, point / 7.0).r;
	vec2 uneven_point = point + vec2(grain - 0.5) * 0.38;
	float coverage = max(
		furrow_plot_coverage(furrow_plot_a, uneven_point),
		furrow_plot_coverage(furrow_plot_b, uneven_point)
	);
	coverage *= 1.0 - water_coverage(surface);
	float row = fract((uneven_point.x + uneven_point.y * 0.12) / 1.05);
	float ridge = smoothstep(0.18, 0.34, row) * (1.0 - smoothstep(0.62, 0.9, row));
	vec3 earth = mix(furrow_earth_color.rgb, furrow_ridge_color.rgb, ridge);
	earth *= mix(0.76, 1.16, grain);
	return mix(surface, earth, coverage * 0.73);
}

void fragment() {
	vec2 surface_uv = (UV - vec2(0.5)) * surface_uv_scale + vec2(0.5);
	// Reflect beyond the source image so enlarged corridors keep detail without clamped strips.
	surface_uv = vec2(1.0) - abs(mod(surface_uv, vec2(2.0)) - vec2(1.0));
	vec3 surface = texture(surface_texture, surface_uv).rgb;
	if (water_motion_enabled) {
		surface = animate_water(surface, surface_uv);
	}
	surface = mix(surface * dry_ground_tint.rgb, surface, water_coverage(surface));
	if (furrow_plot_a.z > 0.0 || furrow_plot_b.z > 0.0) {
		surface = paint_furrows(surface, world_xz);
	}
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
