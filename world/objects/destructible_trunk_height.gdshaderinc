// Compress only the bare trunk; translate the crown without scaling its leaves.
uniform float trunk_height_ratio : hint_range(0.1, 1.0) = 1.0;
uniform float trunk_fraction : hint_range(0.0, 0.9) = 0.34;

float compressed_height_ratio() {
	return 1.0 - trunk_fraction * (1.0 - trunk_height_ratio);
}

float original_height_fraction(float compressed_height) {
	float trunk_top = trunk_fraction * trunk_height_ratio;
	return compressed_height < trunk_top
		? compressed_height / trunk_height_ratio
		: compressed_height + trunk_fraction * (1.0 - trunk_height_ratio);
}
