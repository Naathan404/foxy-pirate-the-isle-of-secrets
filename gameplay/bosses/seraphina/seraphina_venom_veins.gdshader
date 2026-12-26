shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, unshaded;

#include "res://gameplay/bosses/seraphina/seraphina_crumble.gdshaderinc"

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform float phase_glow_strength : hint_range(0.0, 3.0) = 0.38;
uniform vec4 vein_color : source_color = vec4(0.22, 0.85, 0.34, 1.0);
uniform float shadow_contrast : hint_range(0.8, 2.0) = 1.18;
uniform vec4 rim_color : source_color = vec4(0.16, 0.82, 0.32, 1.0);
uniform float rim_strength : hint_range(0.0, 2.5) = 0.45;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform bool clip_below_ground = false;
uniform float ground_height = 0.0;
uniform bool is_face = false;
uniform bool phase_eyes = false;
uniform vec4 corrupt_tint : source_color = vec4(0.86, 0.92, 0.86, 1.0);
uniform float pulse_speed : hint_range(0.5, 8.0) = 3.2;
// 1 = a dark shape in the mist: only the rim still shows.
uniform float shroud : hint_range(0.0, 1.0) = 0.0;
// With shroud: how much of the shape can be seen.
uniform float shroud_reveal : hint_range(0.0, 1.0) = 1.0;
uniform vec4 shroud_color : source_color = vec4(0.05, 0.09, 0.09, 1.0);
varying float world_height;


void vertex() {
	world_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}


void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	if (tex.a < 0.08) {
		discard;
	}

	if (clip_below_ground && world_height < ground_height) {
		discard;
	}

	// The pictures are a few meters tall, so the holes match those in the skin.
	float burn = crumble_burn(UV * vec2(1.0, 5.0), 0.0);
	if (burn > 0.0) {
		discard;
	}

	float rim_step = 0.012;
	float neighbor_min = min(
		min(
			texture(albedo_texture, UV + vec2(rim_step, 0.0)).a,
			texture(albedo_texture, UV - vec2(rim_step, 0.0)).a
		),
		min(
			texture(albedo_texture, UV + vec2(0.0, rim_step)).a,
			texture(albedo_texture, UV - vec2(0.0, rim_step)).a
		)
	);
	float rim_factor = clamp((1.0 - neighbor_min) * tex.a * 1.4, 0.0, 1.0);
	float rim_pulse = 0.8 + 0.2 * sin(TIME * (pulse_speed * 0.85));

	float wave_a = sin(UV.x * 34.0 + UV.y * 18.0 + TIME * 1.4);
	float wave_b = cos(UV.x * 22.0 - UV.y * 29.0 - TIME * 1.1);
	float vein_pattern = smoothstep(0.76, 0.96, abs(wave_a * wave_b));
	float scale_mask = smoothstep(0.012, 0.13, tex.g - tex.r);
	float pulse = 0.7 + 0.3 * sin(TIME * pulse_speed + UV.y * 6.0);

	vec3 base_rgb = pow(max(tex.rgb, vec3(0.0)), vec3(shadow_contrast)) * corrupt_tint.rgb;
	if (is_face && phase_eyes) {
		float iris = smoothstep(0.34, 0.62, tex.g - tex.b) * step(0.48, UV.x);
		base_rgb = mix(base_rgb, vec3(1.0, 0.14, 0.11) * (0.65 + 0.35 * tex.r), iris);
	}
	base_rgb = mix(base_rgb, shroud_color.rgb, shroud);
	vec3 vein_emission = vein_color.rgb * vein_pattern * scale_mask * phase_glow_strength * pulse;
	vec3 rim_emission = rim_color.rgb * rim_factor * rim_strength * rim_pulse;
	vec3 final_rgb = base_rgb + vein_emission + rim_emission;
	final_rgb = mix(final_rgb, vec3(1.0), hit_flash);

	ALBEDO = crumble_tint(final_rgb, 0.0, burn);
	ALPHA = tex.a * mix(1.0, shroud_reveal, shroud);
}
