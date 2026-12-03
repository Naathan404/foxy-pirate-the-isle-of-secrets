shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D chain_texture : source_color, filter_linear, repeat_enable;
uniform vec4 charge_color : source_color = vec4(0.35, 0.95, 1.0, 1.0);
// How hard tide power runs through the links, and how fast its pulses travel back to Foxy.
uniform float charge : hint_range(0.0, 1.0) = 0.6;
uniform float pulse_speed = 5.0;

void fragment() {
	vec4 pixel = texture(chain_texture, vec2(fract(UV.x), UV.y));
	if (pixel.a < 0.02) {
		discard;
	}
	float pulse = pow(0.5 + 0.5 * sin((UV.x * 1.9 + TIME * pulse_speed) * 3.14159), 6.0);
	vec3 lit = mix(pixel.rgb, charge_color.rgb, charge * (0.22 + pulse * 0.6));
	ALBEDO = lit * (1.0 + charge * pulse * 0.9);
	ALPHA = pixel.a;
}
