shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

const int MAX_CIRCLES = 40;

uniform sampler2D mud_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D trail_map : filter_linear, repeat_disable;

uniform int circle_count = 0;
uniform vec4 circles[40];
uniform vec2 cluster_world_min = vec2(-5.0, -3.0);
uniform vec2 cluster_world_size = vec2(10.0, 6.0);
uniform vec2 world_tile_scale = vec2(0.24, 0.24);
uniform float metaball_smoothness : hint_range(0.1, 3.0) = 1.05;
uniform float seed_offset = 0.0;
uniform float edge_softness : hint_range(0.05, 1.5) = 0.6;
uniform float swirl_speed : hint_range(0.0, 1.5) = 0.16;
uniform float sheen_strength : hint_range(0.0, 0.7) = 0.28;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

uniform vec4 mud_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 bank_soil_color : source_color = vec4(0.2, 0.23, 0.19, 1.0);
uniform vec4 deep_mire_color : source_color = vec4(0.08, 0.09, 0.08, 1.0);
uniform vec4 wet_sheen_color : source_color = vec4(0.56, 0.54, 0.34, 1.0);
uniform vec4 ridge_mud_color : source_color = vec4(0.46, 0.35, 0.21, 1.0);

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

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / max(k, 0.001), 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float compute_cluster_sdf(vec2 wpos) {
	if (circle_count <= 0) {
		return 10.0;
	}
	float d = length(wpos - circles[0].xy) - circles[0].z;
	float d_min = d;
	for (int i = 1; i < MAX_CIRCLES; i++) {
		if (i >= circle_count) {
			break;
		}
		float di = length(wpos - circles[i].xy) - circles[i].z;
		d = smin(d, di, metaball_smoothness);
		d_min = min(d_min, di);
	}
	// Many overlapping circles make smin run away far past every circle; cap the bulge.
	d = max(d, d_min - metaball_smoothness * 0.25);
	float n = fbm(wpos * 0.44 + vec2(seed_offset, -seed_offset * 0.7));
	float n_fine = noise2(wpos * 1.18 - vec2(seed_offset * 0.5));
	float wobble = (n - 0.5) * 0.44 + (n_fine - 0.5) * 0.14;
	return d + wobble;
}

void fragment() {
	float shore_sdf = compute_cluster_sdf(world_xz);
	if (shore_sdf > edge_softness) {
		discard;
	}

	float shore_factor = 1.0 - smoothstep(-edge_softness * 0.80, edge_softness, shore_sdf);
	float interior_depth = clamp(-shore_sdf * 0.58, 0.0, 1.0);

	// Slow organic mud creep in deeper bog zones while keeping unified coastline smooth.
	float t = TIME * swirl_speed + seed_offset;
	vec2 tiled_uv = world_xz * world_tile_scale;
	float flow_n = noise2(world_xz * 0.65 + vec2(t * 0.4, -t * 0.32));
	vec2 creep_offset = vec2(
		sin(world_xz.y * 0.9 + t * 1.1 + flow_n * 2.0),
		cos(world_xz.x * 0.85 - t * 0.9 + flow_n * 2.0)
	) * (0.018 * interior_depth);

	vec3 tex_col = texture(mud_texture, tiled_uv + creep_offset).rgb * mud_tint.rgb;
	vec3 col = mix(bank_soil_color.rgb, tex_col, smoothstep(0.0, 0.38, interior_depth));

	// Darken deeper bog center subtly across the seamless multi-circle pool.
	float moisture_var = fbm(world_xz * 0.55 - vec2(t * 0.14, t * 0.11));
	col = mix(col, deep_mire_color.rgb, clamp(interior_depth * (0.30 + 0.26 * moisture_var), 0.0, 0.62));

	// Ambient glistening mud sheen bands flowing continuously across merged regions.
	float sheen_wave = smoothstep(0.64, 0.92, moisture_var) * interior_depth * sheen_strength;
	col = mix(col, wet_sheen_color.rgb, sheen_wave);

	// Persistent Mud Footprint heightfield mapped cleanly in world XZ across the whole cluster.
	vec2 trail_uv = clamp(
		(world_xz - cluster_world_min) / max(cluster_world_size, vec2(0.1)),
		vec2(0.0),
		vec2(1.0)
	);
	vec2 trail_texel = vec2(1.0 / 128.0);
	vec3 t_c = texture(trail_map, trail_uv).rgb;
	vec3 t_x = texture(trail_map, clamp(trail_uv + vec2(trail_texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb;
	vec3 t_y = texture(trail_map, clamp(trail_uv + vec2(0.0, trail_texel.y), vec2(0.0), vec2(1.0))).rgb;

	float height_c = t_c.g * 0.55 - t_c.r;
	float height_x = t_x.g * 0.55 - t_x.r;
	float height_y = t_y.g * 0.55 - t_y.r;
	vec2 slope = vec2(height_x - height_c, height_y - height_c);
	float relief_light = clamp(
		dot(normalize(vec3(-slope.x * 14.0, -slope.y * 14.0, 1.0)), normalize(vec3(-0.55, -0.7, 0.45))),
		0.0,
		1.0
	);

	float rut = smoothstep(0.08, 0.84, t_c.r);
	float rim = smoothstep(0.14, 0.72, t_c.g) * (1.0 - smoothstep(0.04, 0.30, t_c.r));
	float ripple_wet = smoothstep(0.08, 0.78, t_c.b);

	col = mix(col, deep_mire_color.rgb * 0.36, rut * 0.86);
	col = mix(col, ridge_mud_color.rgb, rim * (0.26 + 0.36 * relief_light));
	col = mix(col, wet_sheen_color.rgb, clamp(rut * 0.22 * relief_light + ripple_wet * 0.42, 0.0, 0.56));

	ALBEDO = col;
	ALPHA = clamp(shore_factor * opacity * mud_tint.a, 0.0, 1.0);
}
