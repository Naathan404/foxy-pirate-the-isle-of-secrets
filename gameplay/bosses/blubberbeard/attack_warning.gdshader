shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Ground warning of Blubberbeard's round attacks, drawn on one flat quad. The rim marks the exact
// damage radius; the fill grows from the centre and reaches the rim as the blow lands, then holds.

uniform vec4 warning_color : source_color = vec4(1.0, 0.16, 0.05, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.74, 0.3, 1.0);
uniform vec4 ink_color : source_color = vec4(0.16, 0.02, 0.03, 1.0);
// Widths as shares of the quad's half size, set from the radius in metres.
uniform float edge_ratio = 0.96;
uniform float rim_ratio = 0.04;
uniform float ink_ratio = 0.015;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float spin = 0.35;

void fragment() {
	vec2 centred = (UV - 0.5) * 2.0;
	float r = length(centred);
	float aa = fwidth(r);
	float inside = 1.0 - smoothstep(edge_ratio - aa, edge_ratio, r);
	float outline = 1.0 - smoothstep(edge_ratio + ink_ratio - aa, edge_ratio + ink_ratio, r);
	float rim = inside * smoothstep(edge_ratio - rim_ratio - aa, edge_ratio - rim_ratio, r);
	float local = r / edge_ratio;

	float filled = 1.0 - smoothstep(progress - aa, progress, local);
	float front = filled * smoothstep(progress - 0.16, progress, local);
	// Broken inner ring turning with the wind-up.
	float turn = atan(centred.y, centred.x) / TAU + TIME * spin * 0.1;
	float dashes = smoothstep(0.3, 0.34, abs(fract(turn * 14.0) - 0.5))
		* smoothstep(0.05, 0.03, abs(local - 0.82));
	float urgent = smoothstep(0.7, 1.0, progress) * step(progress, 0.999) * (0.5 + 0.5 * sin(TIME * 26.0));

	vec3 color = mix(warning_color.rgb, hot_color.rgb, max(rim * (0.35 + 0.65 * urgent), front * 0.7));
	float alpha = inside * (0.18 + filled * 0.28 + front * 0.3 + dashes * 0.35 + urgent * 0.12);
	alpha = max(alpha, rim * 0.95);
	float ink = outline * (1.0 - inside);
	ALBEDO = mix(color, ink_color.rgb, ink);
	ALPHA = clamp(max(alpha, ink * 0.7), 0.0, 1.0);
}
