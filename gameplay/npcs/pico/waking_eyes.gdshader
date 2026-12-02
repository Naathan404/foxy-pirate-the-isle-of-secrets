shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float openness : hint_range(0.0, 1.0) = 0.0;
uniform float haze : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float eyelid = abs(p.y) + p.x * p.x * 0.28;
	float aperture = smoothstep(openness * 1.5 - 0.10, openness * 1.5, eyelid);
	vec3 blurred = textureLod(screen_texture, SCREEN_UV, haze * 3.5).rgb;
	vec3 fog = mix(blurred, vec3(0.21, 0.29, 0.32), haze * 0.22);
	COLOR = vec4(mix(fog, vec3(0.005, 0.009, 0.014), aperture), 1.0);
}
