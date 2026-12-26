shader_type spatial;
render_mode unshaded, cull_back;

// A drum-tight bulb of venom with a drawn outline. It throbs faster and glows brighter the
// closer it is to bursting.
uniform vec4 venom_color : source_color = vec4(0.46, 0.96, 0.36, 1.0);
uniform vec4 deep_color : source_color = vec4(0.10, 0.30, 0.12, 1.0);
uniform vec4 ink_color : source_color = vec4(0.03, 0.06, 0.04, 1.0);
uniform sampler2D noise_texture : repeat_enable, filter_linear_mipmap;
uniform float charge : hint_range(0.0, 1.0) = 0.0;

varying vec3 bulb;

float throb() {
	return 0.5 + 0.5 * sin(TIME * mix(7.0, 30.0, charge * charge));
}

void vertex() {
	bulb = NORMAL;
	float wobble = sin(NORMAL.x * 5.0 + TIME * 6.0) * sin(NORMAL.y * 4.0 - TIME * 5.0);
	VERTEX *= 1.0 + throb() * mix(0.03, 0.11, charge) + wobble * 0.04;
}

void fragment() {
	float facing = dot(normalize(NORMAL), normalize(VIEW));
	vec2 at = vec2(atan(bulb.x, bulb.z) / TAU, bulb.y * 0.4);
	float veins = 1.0 - smoothstep(0.02, 0.07, abs(texture(noise_texture, at * vec2(2.0, 1.0)).r - 0.5));
	float bubbles = smoothstep(0.60, 0.72, texture(noise_texture, at * 3.0 - vec2(0.0, TIME * 0.12)).r);
	float ripe = mix(0.35, 1.0, charge) * mix(0.75, 1.0, throb());
	vec3 color = mix(deep_color.rgb, venom_color.rgb, clamp(ripe * (0.35 + facing * 0.75), 0.0, 1.0));
	color = mix(color, venom_color.rgb * 1.25 + 0.15, bubbles * 0.55);
	color = mix(color, deep_color.rgb, veins * 0.55);
	// A wet highlight towards the light.
	float shine = smoothstep(0.955, 0.975, dot(bulb, normalize(vec3(-0.45, 0.75, 0.50))));
	color = mix(color, vec3(1.0), shine * 0.85);
	ALBEDO = mix(ink_color.rgb, color, smoothstep(0.30, 0.36, facing));
}
