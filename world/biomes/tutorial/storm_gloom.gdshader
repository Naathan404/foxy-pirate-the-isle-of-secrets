shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Post-storm overlay drawn over the world and under the HUD. Premultiplied blending lets one
// pass both darken (alpha) and add light (rgb): far lightning brightens, while the
// vignette and the heavy overcast at the top of the screen sink into a cold shadow tint.

uniform vec4 shadow_color : source_color = vec4(0.008, 0.02, 0.035, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.5;
uniform float vignette_inner_radius : hint_range(0.0, 1.0) = 0.38;
uniform float overcast_strength : hint_range(0.0, 0.6) = 0.16;
// Very slow swell of the gloom, like clouds thickening and thinning overhead.
uniform float gloom_swell : hint_range(0.0, 0.3) = 0.06;
uniform float gloom_swell_speed = 0.06;

uniform vec4 lightning_color : source_color = vec4(0.66, 0.78, 0.95, 1.0);
uniform float lightning_strength : hint_range(0.0, 0.5) = 0.11;
uniform float lightning_period_seconds = 9.0;
// Share of periods that actually flash, so the storm rumbles irregularly.
uniform float lightning_chance : hint_range(0.0, 1.0) = 0.55;

float hash11(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

float lightning_flash() {
	float slot = floor(TIME / lightning_period_seconds);
	float seconds_in_slot = TIME - slot * lightning_period_seconds;
	float strikes = step(1.0 - lightning_chance, hash11(slot + 3.7));
	float start = hash11(slot + 11.3) * max(lightning_period_seconds - 1.5, 0.0);
	float t = seconds_in_slot - start;
	// A bright first pulse, then a weaker double flicker as the bolt dies away.
	float flash = exp(-pow((t - 0.05) / 0.035, 2.0));
	flash += 0.55 * exp(-pow((t - 0.22) / 0.05, 2.0));
	flash += 0.3 * exp(-pow((t - 0.42) / 0.08, 2.0));
	return flash * strikes;
}

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 centred = (UV - 0.5) * vec2(aspect, 1.0);
	float edge = length(centred) / length(vec2(aspect, 1.0) * 0.5);
	float swell = 1.0 + gloom_swell * sin(TIME * gloom_swell_speed * 6.2831);
	float vignette = smoothstep(vignette_inner_radius, 1.0, edge) * vignette_strength;
	float overcast = pow(1.0 - UV.y, 2.0) * overcast_strength;
	float flash = lightning_flash();
	float sky_light = flash * (1.0 - UV.y * 0.7);

	float shade = clamp((vignette + overcast) * swell - sky_light * 0.6, 0.0, 0.92);
	vec3 light = lightning_color.rgb * sky_light * lightning_strength;
	COLOR = vec4(light + shadow_color.rgb * shade, shade);
}
