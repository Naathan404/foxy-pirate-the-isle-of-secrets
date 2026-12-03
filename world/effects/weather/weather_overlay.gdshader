shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Screen-wide mood for a Coral Valley weather zone, drawn over the world and under the HUD.
// Premultiplied blending lets one pass darken (alpha) and add light (rgb). It never draws rain
// streaks: rain is world-space particles. `strike_flash` is driven by RoomWeather when a real
// strike lands; the faint self-timed flicker only suggests a storm far away.

uniform vec4 shadow_color : source_color = vec4(0.008, 0.02, 0.035, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.5;
uniform float vignette_inner_radius : hint_range(0.0, 1.0) = 0.38;
uniform float overcast_strength : hint_range(0.0, 0.6) = 0.16;
uniform float gloom_swell : hint_range(0.0, 0.3) = 0.06;
uniform float gloom_swell_speed = 0.06;

// Warm haze rising from the bottom of the screen (forge smoke); 0 for storms.
uniform vec4 haze_color : source_color = vec4(1.0, 0.45, 0.16, 1.0);
uniform float haze_strength : hint_range(0.0, 0.4) = 0.0;
uniform float haze_speed = 0.05;

uniform vec4 lightning_color : source_color = vec4(0.66, 0.78, 0.95, 1.0);
uniform float distant_lightning_strength : hint_range(0.0, 0.5) = 0.08;
uniform float lightning_period_seconds = 9.0;
uniform float lightning_chance : hint_range(0.0, 1.0) = 0.5;
uniform float strike_flash : hint_range(0.0, 1.0) = 0.0;
uniform float strike_flash_strength : hint_range(0.0, 1.0) = 0.35;

float hash11(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

float distant_flash() {
	float slot = floor(TIME / lightning_period_seconds);
	float seconds_in_slot = TIME - slot * lightning_period_seconds;
	float strikes = step(1.0 - lightning_chance, hash11(slot + 3.7));
	float start = hash11(slot + 11.3) * max(lightning_period_seconds - 1.5, 0.0);
	float t = seconds_in_slot - start;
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

	float far_light = distant_flash() * distant_lightning_strength * (1.0 - UV.y * 0.7);
	float near_light = strike_flash * strike_flash_strength;
	float shade = clamp((vignette + overcast) * swell - (far_light + near_light) * 0.8, 0.0, 0.92);

	vec2 haze_uv = vec2(UV.x * aspect * 2.0, UV.y * 2.0 + TIME * haze_speed);
	float haze_body = noise2(haze_uv) * 0.6 + noise2(haze_uv * 2.3 + 4.1) * 0.4;
	float haze = haze_strength * smoothstep(0.25, 1.0, UV.y) * (0.6 + haze_body * 0.8);

	vec3 light = lightning_color.rgb * (far_light + near_light);
	light += haze_color.rgb * haze;
	COLOR = vec4(light + shadow_color.rgb * shade, shade);
}
