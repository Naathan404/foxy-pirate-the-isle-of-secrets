shader_type canvas_item;

// Rounds the corners of a torn paper sheet the way the menu panels are rounded
// (ui/shared/menu_chart_panel.tres: a small radius on the left, a large one on the right).
// The mask follows the outer torn edge of the art, so only the corners are cut.

// Size of the drawn rect, in pixels.
uniform vec2 rect_size = vec2(100.0);
// Distance from each rect edge to the paper edge, in pixels: left, top, right, bottom.
uniform vec4 insets = vec4(6.0, 8.0, 4.0, 2.0);
// Corner radii in pixels: top-left, top-right, bottom-right, bottom-left.
uniform vec4 radii = vec4(12.0, 36.0, 36.0, 12.0);

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 low = insets.xy;
	vec2 high = rect_size - insets.zw;
	vec2 p = local_pos - (low + high) * 0.5;
	vec2 half_size = (high - low) * 0.5;
	float r = p.x < 0.0 ? (p.y < 0.0 ? radii.x : radii.w) : (p.y < 0.0 ? radii.y : radii.z);
	vec2 q = abs(p) - half_size + r;
	float outside = min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
	// One pixel of soft edge.
	COLOR.a *= clamp(0.5 - outside, 0.0, 1.0);
}
