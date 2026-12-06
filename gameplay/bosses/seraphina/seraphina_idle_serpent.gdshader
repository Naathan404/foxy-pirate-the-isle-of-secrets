shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled;

// Drives a continuous serpentine idle on top of Seraphina's Sprite3D frames:
// mangrove roots stay anchored at the base while a traveling S-wave climbs the
// snake column, coiled loops breathe and shift weight, the head stabilizes like
// a cobra, and the Medusa snake hair writhes independently.
uniform sampler2D sprite_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 frame_uv_offset = vec2(0.0);
uniform vec2 frame_uv_size = vec2(1.0);
uniform float idle_weight : hint_range(0.0, 1.0) = 1.0;
uniform float sway_speed : hint_range(0.5, 6.0) = 2.1;
uniform float spine_sway_amplitude : hint_range(0.0, 0.1) = 0.010;
uniform float spine_wave_cycles : hint_range(1.0, 14.0) = 6.2;
uniform float torso_breathe_amplitude : hint_range(0.0, 0.05) = 0.008;
uniform float coil_breathe_amplitude : hint_range(0.0, 0.06) = 0.008;
uniform float hair_writhe_amplitude : hint_range(0.0, 0.04) = 0.007;
uniform float lean_angle : hint_range(-1.0, 1.0) = 0.0;
uniform vec4 curse_glow_color : source_color = vec4(0.45, 1.0, 0.16, 1.0);
uniform float curse_glow_strength : hint_range(0.0, 1.5) = 0.42;
uniform float mood_darken : hint_range(0.0, 1.0) = 0.34;

const vec2 QUAD_EXPANSION = vec2(1.22, 1.08);
const float CENTER_X = 0.52;


void vertex() {
	VERTEX.xy *= QUAD_EXPANSION;
	if (abs(lean_angle) > 0.0001) {
		float s = sin(lean_angle);
		float c = cos(lean_angle);
		VERTEX.xy = vec2(VERTEX.x * c - VERTEX.y * s, VERTEX.x * s + VERTEX.y * c);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}


void fragment() {
	vec2 safe_uv_size = max(frame_uv_size, vec2(0.0001));
	vec2 raw_local_uv = (UV - frame_uv_offset) / safe_uv_size;
	vec2 local_uv = vec2(0.5) + (raw_local_uv - vec2(0.5)) * QUAD_EXPANSION;

	float y_up = clamp(1.0 - local_uv.y, 0.0, 1.0);
	float dx_center = local_uv.x - CENTER_X;
	float phase = TIME * sway_speed;

	// Keep the bottom mangrove roots locked to the ground.
	float root_lock = smoothstep(0.06, 0.18, y_up);

	// Traveling S-wave climbs from the coils through the vertical serpent column;
	// upper torso weaves in a figure-8 cobra sway while keeping facial features rigid.
	float spine_wave = sin(phase - y_up * spine_wave_cycles);
	float waist_anchor_wave = sin(phase - 0.54 * spine_wave_cycles);
	float torso_blend = smoothstep(0.46, 0.72, y_up);
	float cobra_glider = sin(phase - 1.35) * 0.65;
	float body_sway = mix(spine_wave, waist_anchor_wave * 0.45 + cobra_glider, torso_blend);
	float offset_x = body_sway * spine_sway_amplitude * root_lock;

	// Coiled lower snake loops pulse and ripple outward across the roots.
	float coil_band = smoothstep(0.07, 0.17, y_up) * (1.0 - smoothstep(0.32, 0.46, y_up));
	float coil_pulse = sin(phase - abs(dx_center) * 7.5) * coil_breathe_amplitude;
	offset_x += sign(dx_center) * abs(dx_center) * 1.9 * coil_pulse * coil_band;
	float coil_heave = sin(phase + dx_center * 5.2) * coil_breathe_amplitude * 0.65 * coil_band;

	// Chest breathing + subtle figure-8 dip lift shoulders and head naturally.
	float figure_eight_dip = cos(phase * 2.0) * torso_breathe_amplitude * 0.45;
	float breath_lift = smoothstep(0.38, 0.64, y_up)
		* (sin(phase + 0.7) * torso_breathe_amplitude + figure_eight_dip);
	float rib_band = smoothstep(0.46, 0.60, y_up) * (1.0 - smoothstep(0.70, 0.82, y_up));
	offset_x += dx_center * sin(phase + 0.7) * torso_breathe_amplitude * 0.65 * rib_band;
	float offset_y_up = breath_lift - coil_heave;

	// Medusa snake heads and venom wisp writhe continuously outside the central face.
	float outer_side = smoothstep(0.11, 0.21, abs(dx_center));
	float top_crown = smoothstep(0.91, 0.97, y_up);
	float hair_zone = smoothstep(0.71, 0.82, y_up) * max(outer_side, top_crown);
	offset_x += sin(TIME * 3.1 + local_uv.y * 16.0 + local_uv.x * 7.0)
		* hair_writhe_amplitude * hair_zone;
	offset_y_up += cos(TIME * 2.6 + local_uv.x * 13.0)
		* hair_writhe_amplitude * 0.75 * hair_zone;

	vec2 sample_local_uv = local_uv - vec2(offset_x, -offset_y_up) * idle_weight;
	if (
		sample_local_uv.x <= 0.002
		|| sample_local_uv.x >= 0.998
		|| sample_local_uv.y <= 0.002
		|| sample_local_uv.y >= 0.998
	) {
		discard;
	}

	vec2 sample_uv = frame_uv_offset + sample_local_uv * safe_uv_size;
	vec4 texel = texture(sprite_texture, sample_uv) * COLOR;
	float base_height = clamp(1.0 - sample_local_uv.y, 0.0, 1.0);

	// Ground Seraphina in the dim swamp: deepen contrast and cast soft under-shadow
	// across the lower coiled rings so she never reads as a bright flat sticker.
	vec3 rich_color = mix(texel.rgb, texel.rgb * texel.rgb, 0.24);
	vec3 under_shadow = mix(vec3(0.46, 0.56, 0.49), vec3(0.92, 0.95, 0.90), smoothstep(0.05, 0.58, base_height));
	vec3 moody_rgb = mix(texel.rgb, rich_color * under_shadow, mood_darken);

	// Subtle bioluminescent pulse on bright toxic-green venom, eyes, and hair-snake eyes.
	float green_dominance = texel.g - max(texel.r * 0.92, texel.b);
	float venom_mask = smoothstep(0.14, 0.34, green_dominance) * smoothstep(0.42, 0.72, texel.g);
	float glow_pulse = 0.78 + 0.22 * sin(TIME * 3.1 - base_height * 4.0);
	vec3 venom_emission = curse_glow_color.rgb * venom_mask * curse_glow_strength * glow_pulse;

	ALBEDO = moody_rgb;
	EMISSION = venom_emission;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
