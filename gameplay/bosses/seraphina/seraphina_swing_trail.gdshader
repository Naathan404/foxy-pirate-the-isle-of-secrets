shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

// Air torn open behind the swinging tail. UV.x runs from the oldest step to the newest one,
// UV.y from the root of the swing to the tip.
uniform vec4 streak_color : source_color = vec4(1.0, 0.86, 0.36, 1.0);

void fragment() {
	float fresh = pow(UV.x, 1.4);
	float grain = 0.60 + 0.40 * sin(UV.y * 46.0 + UV.x * 3.0);
	float body = smoothstep(0.15, 0.75, UV.y) * grain;
	ALBEDO = mix(streak_color.rgb, vec3(1.0), smoothstep(0.6, 1.0, UV.x) * 0.6);
	ALPHA = fresh * body * 0.85 * streak_color.a;
}
