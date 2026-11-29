shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D mud_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D trail_map : filter_linear, repeat_disable;

uniform vec2 zone_size = vec2(10.0, 6.5);
uniform vec2 world_tile_scale = vec2(0.24, 0.24);
uniform float shape_mode = 0.0;
uniform float seed_offset = 0.0;
uniform float edge_softness = 0.14;
uniform float swirl_speed : hint_range(0.0, 1.5) = 0.16;
uniform float sheen_strength : hint_range(0.0, 0.7) = 0.28;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

uniform vec4 mud_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 bank_soil_color : source_color = vec4(0.37, 0.34, 0.22, 1.0);
uniform vec4 deep_mire_color : source_color = vec4(0.14, 0.10, 0.07, 1.0);
uniform vec4 wet_sheen_color : source_color = vec4(0.64, 0.56, 0.39, 1.0);
uniform vec4 ridge_mud_color : source_color = vec4(0.49, 0.39, 0.26, 1.0);

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += noise2(p) * amp;
		p = p * 2.07 + vec2(13.1, 7.7);
		amp *= 0.5;
	}
	return v;
}

float compute_shore_sdf(vec2 uv) {
	vec2 p = (uv - vec2(0.5)) * 2.0;
	float n = fbm(world_xz * 0.42 + vec2(seed_offset, -seed_offset * 0.7));
	float n_fine = noise2(world_xz * 1.15 - vec2(seed_offset * 0.5));
	float warp = (n - 0.5) * 0.28 + (n_fine - 0.5) * 0.10;

	if (shape_mode > 1.5) {
		// Broad marsh with rounded corners and organic muddy coastline.
		vec2 q = abs(p) - vec2(0.68);
		float box_d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
		return box_d * 1.1 + warp * 0.55;
	}
	if (shape_mode > 0.5) {
		// Meandering bog channel curved naturally across X.
		float curve = sin(p.x * 2.3 + seed_offset) * 0.18;
		vec2 cp = vec2(p.x, p.y - curve);
		float d = length(vec2(cp.x * 0.92, cp.y * 1.08));
		return (d - 0.84) + warp * 0.48;
	}
	// Organic meandering swamp terrain tract.
	float ang = atan(p.y, p.x);
	float lobe = sin(ang * 2.0 + seed_offset) * 0.08 + cos(ang * 3.0 - seed_offset * 1.4) * 0.06;
	return (length(p) - (0.86 + lobe)) + warp * 0.45;
}

void fragment() {
	float shore_sdf = compute_shore_sdf(UV);
	if (shore_sdf > edge_softness) {
		discard;
	}

	float shore_factor = 1.0 - smoothstep(-edge_softness * 0.85, edge_softness, shore_sdf);
	float bank_band = smoothstep(edge_softness * 0.5, -0.02, shore_sdf)
		* (1.0 - smoothstep(-0.02, -edge_softness * 1.35, shore_sdf));
	float interior_depth = clamp(-shore_sdf * 1.65, 0.0, 1.0);

	// Slow organic mud creep in deeper bog zones while keeping shorelines grounded.
	float t = TIME * swirl_speed + seed_offset;
	vec2 tiled_uv = world_xz * world_tile_scale;
	float flow_n = noise2(world_xz * 0.65 + vec2(t * 0.4, -t * 0.32));
	vec2 creep_offset = vec2(
		sin(world_xz.y * 0.9 + t * 1.1 + flow_n * 2.0),
		cos(world_xz.x * 0.85 - t * 0.9 + flow_n * 2.0)
	) * (0.018 * interior_depth);

	vec3 tex_col = texture(mud_texture, tiled_uv + creep_offset).rgb * mud_tint.rgb;
	vec3 col = mix(bank_soil_color.rgb, tex_col, smoothstep(0.0, 0.35, interior_depth));

	// Darken deeper bog center subtly + wet ink-toned shoreline edge.
	float moisture_var = fbm(world_xz * 0.55 - vec2(t * 0.14, t * 0.11));
	col = mix(col, deep_mire_color.rgb, clamp(interior_depth * (0.28 + 0.25 * moisture_var), 0.0, 0.58));
	col = mix(col, deep_mire_color.rgb * 0.85, bank_band * 0.46);

	// Ambient glistening mud sheen bands (zero circles/bubbles in shader).
	float sheen_wave = smoothstep(0.64, 0.92, moisture_var) * interior_depth * sheen_strength;
	col = mix(col, wet_sheen_color.rgb, sheen_wave);

	// Persistent Mud Footprint heightfield deformation + subtle displaced ooze rims.
	vec2 trail_texel = vec2(1.0 / 128.0);
	vec3 t_c = texture(trail_map, UV).rgb;
	vec3 t_x = texture(trail_map, clamp(UV + vec2(trail_texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb;
	vec3 t_y = texture(trail_map, clamp(UV + vec2(0.0, trail_texel.y), vec2(0.0), vec2(1.0))).rgb;

	float height_c = t_c.g * 0.55 - t_c.r;
	float height_x = t_x.g * 0.55 - t_x.r;
	float height_y = t_y.g * 0.55 - t_y.r;
	vec2 slope = vec2(height_x - height_c, height_y - height_c);
	float relief_light = clamp(dot(normalize(vec3(-slope.x * 14.0, -slope.y * 14.0, 1.0)), normalize(vec3(-0.55, -0.7, 0.45))), 0.0, 1.0);

	float rut = smoothstep(0.08, 0.84, t_c.r);
	float rim = smoothstep(0.14, 0.72, t_c.g) * (1.0 - smoothstep(0.04, 0.30, t_c.r));
	float ripple_wet = smoothstep(0.08, 0.78, t_c.b);

	// Soft round footprint pocket fills with dark murky water while displaced edge catches warm sheen.
	col = mix(col, deep_mire_color.rgb * 0.36, rut * 0.86);
	col = mix(col, ridge_mud_color.rgb, rim * (0.26 + 0.36 * relief_light));
	col = mix(col, wet_sheen_color.rgb, clamp(rut * 0.22 * relief_light + ripple_wet * 0.42, 0.0, 0.56));

	ALBEDO = col;
	ALPHA = clamp(shore_factor * opacity * mud_tint.a, 0.0, 1.0);
}
