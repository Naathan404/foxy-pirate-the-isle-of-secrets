// Madame Croak's colour: only the red family of the shared menu art turns violet, so cream
// paper, gold trim and neutral shadows stay exactly as they are in the other shops.
const float CROAK_HUE = 0.76;
const float RED_FROM = 0.86;
const float RED_TO = 0.045;

vec3 croak_recolor(vec3 color) {
	float high = max(color.r, max(color.g, color.b));
	float low = min(color.r, min(color.g, color.b));
	float chroma = high - low;
	if (chroma <= 0.0001 || high != color.r) {
		return color;
	}
	float hue = fract((color.g - color.b) / chroma / 6.0);
	if (hue < RED_FROM && hue > RED_TO) {
		return color;
	}
	vec3 wheel = abs(fract(CROAK_HUE + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return low + chroma * clamp(wheel - 1.0, 0.0, 1.0);
}
