shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float blur_lod = 3.0;
uniform float darkness = 0.7;

void fragment() {
	vec3 background = textureLod(screen_texture, SCREEN_UV, strength * blur_lod).rgb;
	COLOR = vec4(background * (1.0 - strength * darkness), COLOR.a);
}
