shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float grayscale_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 screen = texture(screen_texture, SCREEN_UV);
	float luminance = dot(screen.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(mix(screen.rgb, vec3(luminance), grayscale_amount), 1.0);
}
