shader_type particles;
// As in the shader Godot generates, USERDATA1 keeps the velocity between steps.
render_mode disable_velocity;

// Motion of a ParticleProcessMaterial with turbulence, one program for every effect that has it.
// turbulent_particles.gd copies the values from the effect's own material, so each uniform is
// named after the property it takes.
//
// The formulas, and the order in which random numbers are drawn, are those of the shader Godot
// generates (MIT licence; curl noise by Isaac Cohen), so particles keep their paths. The noise
// alone is written differently: Godot writes out each of its 12 x 16 lattice corners, which
// costs a graphics driver 2-4 s to compile, or 11-15 s through Direct3D. Here they are loops
// whose length is a uniform, since drivers write out a loop of known length again.

const int EMISSION_SHAPE_BOX = 3;
const float SMALLEST_SCALE = 0.001;
const float SMALLEST_LIMITED_SPEED = 0.001;
// How ParticleProcessMaterial turns turbulence_noise_scale (0-10) into a frequency.
const float NOISE_SCALE_EXPONENT = 0.25;
const float NOISE_SCALE_FACTOR = 2.2493653;
const float NOISE_SCALE_OFFSET = -4.0;
// Distance between the points whose noise is compared, and how strength above 1 widens it.
const float CURL_REACH = 0.001;
const float CURL_REACH_PER_STRENGTH = 70.0;
const vec3 AXES[3] = {vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, 1.0)};
// Far apart in time, the same noise serves as three unrelated fields.
const float FIELD_TIMES[3] = {0.0, 1.7320508 * 2048.333333, -1.7320508 * 2048.333333};

uniform float lifetime_randomness = 0.0;
uniform int emission_shape = 1;
uniform float emission_sphere_radius = 1.0;
uniform vec3 emission_box_extents = vec3(1.0);
uniform float angle_min = 0.0;
uniform float angle_max = 0.0;
uniform vec3 direction = vec3(1.0, 0.0, 0.0);
uniform float spread = 45.0;
uniform float initial_velocity_min = 0.0;
uniform float initial_velocity_max = 0.0;
uniform float angular_velocity_min = 0.0;
uniform float angular_velocity_max = 0.0;
uniform vec3 gravity = vec3(0.0, -9.8, 0.0);
uniform float damping_min = 0.0;
uniform float damping_max = 0.0;
uniform sampler2D damping_curve : repeat_disable, hint_default_white;
uniform sampler2D velocity_limit_curve : repeat_disable, hint_default_white;
uniform float scale_min = 1.0;
uniform float scale_max = 1.0;
uniform sampler2D scale_curve : repeat_disable, hint_default_white;
uniform vec4 color : source_color = vec4(1.0);
uniform sampler2D color_ramp : repeat_disable, hint_default_white;
uniform float turbulence_noise_strength = 1.0;
uniform float turbulence_noise_scale = 9.0;
uniform vec3 turbulence_noise_speed = vec3(0.0);
uniform float turbulence_noise_speed_random = 0.2;
uniform float turbulence_influence_min = 0.1;
uniform float turbulence_influence_max = 0.1;
uniform sampler2D turbulence_influence_over_life : hint_default_white;
// Whether the material has a velocity_limit_curve; without one the speed is free.
uniform bool limits_velocity = false;
// Fixed lengths of the noise loops; see the top of the file before making them constants.
uniform int curl_samples = 12;
uniform int lattice_corners = 16;

struct Traits {
	float scale;
	float lifetime;
	float angle;
	float angular_velocity;
	float initial_speed;
	float turbulence_influence;
	float damping;
};


uint hash(uint x) {
	x = ((x >> uint(16)) ^ x) * uint(73244475);
	x = ((x >> uint(16)) ^ x) * uint(73244475);
	return (x >> uint(16)) ^ x;
}


float draw_random(inout uint seed) {
	int value = seed == uint(0) ? 305420679 : int(seed);
	int part = value / 127773;
	value = 16807 * (value - part * 127773) - 2836 * part;
	seed = uint(value < 0 ? value + 2147483647 : value);
	return float(seed % uint(65536)) / 65535.0;
}


float draw_between(inout uint seed, float lowest, float highest) {
	return mix(lowest, highest, draw_random(seed));
}


// Passes over the numbers Godot draws for settings that these effects leave alone.
void skip_random(inout uint seed, int count) {
	for (int i = 0; i < count; i++) {
		draw_random(seed);
	}
}


Traits draw_traits(inout uint seed) {
	Traits traits;
	traits.scale = max(draw_between(seed, scale_min, scale_max), SMALLEST_SCALE);
	skip_random(seed, 3); // Hue, animation speed and animation offset.
	traits.lifetime = 1.0 - lifetime_randomness * draw_random(seed);
	traits.angle = draw_between(seed, angle_min, angle_max);
	traits.angular_velocity = draw_between(seed, angular_velocity_min, angular_velocity_max);
	traits.initial_speed = draw_between(seed, initial_velocity_min, initial_velocity_max);
	skip_random(seed, 3); // Directional, radial and orbit velocity.
	traits.turbulence_influence =
			draw_between(seed, turbulence_influence_min, turbulence_influence_max);
	skip_random(seed, 3); // Linear, radial and tangential acceleration.
	traits.damping = draw_between(seed, damping_min, damping_max);
	return traits;
}


vec3 draw_position(inout uint seed) {
	float first = draw_random(seed);
	float second = draw_random(seed);
	float third = draw_random(seed);
	if (emission_shape == EMISSION_SHAPE_BOX) {
		return (vec3(first, second, third) * 2.0 - 1.0) * emission_box_extents;
	}
	float height = first * 2.0 - 1.0;
	float width = sqrt(1.0 - height * height);
	float turn = second * TAU;
	return vec3(width * cos(turn), width * sin(turn), height) * emission_sphere_radius * third;
}


vec3 draw_direction(inout uint seed) {
	float yaw = draw_between(seed, -1.0, 1.0) * radians(spread);
	float pitch = draw_between(seed, -1.0, 1.0) * radians(spread);
	// Spreads the directions evenly over the cone.
	float forward = cos(pitch) / max(0.0001, sqrt(abs(cos(pitch))));
	vec3 axis = length(direction) > 0.0 ? normalize(direction) : vec3(0.0, 0.0, 1.0);
	vec3 side = cross(vec3(0.0, 1.0, 0.0), axis);
	side = length(side) < 0.0001 ? vec3(0.0, 0.0, 1.0) : normalize(side);
	return normalize(
			side * sin(yaw) * forward + cross(side, axis) * sin(pitch) + axis * cos(yaw) * forward);
}


vec4 get_gradient(vec4 corner) {
	vec4 mixed = fract(vec4(
			dot(corner, vec4(0.143081, 0.001724, 0.280166, 0.262771)),
			dot(corner, vec4(0.645401, -0.047791, -0.146698, 0.595016)),
			dot(corner, vec4(-0.499665, -0.095734, 0.425674, -0.207367)),
			dot(corner, vec4(-0.013596, -0.848588, 0.423736, 0.17044))));
	return fract((mixed.xyzw * mixed.yzwx) * 2365.952041) * 2.0 - 1.0;
}


float get_noise(vec4 point) {
	// Rotated against the lattice, so slices through space and time show no grid.
	point = vec4(
			point.xyz + dot(point, vec4(vec3(-0.1666667), -0.5)), dot(point, vec4(0.5)));
	vec4 base = floor(point);
	vec4 offset = point - base;
	vec4 fade = offset * offset * offset * (10.0 + offset * (-15.0 + offset * 6.0));
	float noise = 0.0;
	for (int i = 0; i < lattice_corners; i++) {
		vec4 corner = vec4(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1), float(i >> 3));
		vec4 share = mix(1.0 - fade, fade, corner);
		noise += dot(offset - corner, get_gradient(base + corner))
				* share.x * share.y * share.z * share.w;
	}
	return noise;
}


// The way the turbulence pushes at `position`: the curl of three noise fields.
vec3 get_drift(vec3 position) {
	float frequency = pow(turbulence_noise_scale, NOISE_SCALE_EXPONENT) * NOISE_SCALE_FACTOR
			+ NOISE_SCALE_OFFSET;
	vec4 center = vec4(position * frequency, 0.0)
			+ TIME * vec4(turbulence_noise_speed, turbulence_noise_speed_random);
	float reach = CURL_REACH
			+ max(turbulence_noise_strength - 1.0, 0.0) * CURL_REACH_PER_STRENGTH;
	vec3 curl = vec3(0.0);
	for (int i = 0; i < curl_samples; i++) {
		// Along each axis, the slopes of the other two fields, each from a point on both sides.
		int axis = i / 4;
		int second_field = (i / 2) % 2;
		int field = (axis + 1 + second_field) % 3;
		float side = i % 2 == 0 ? -1.0 : 1.0;
		vec4 point = center + vec4(AXES[axis] * reach * side, FIELD_TIMES[field]);
		float slope = get_noise(point) * side;
		curl += AXES[3 - axis - field] * (second_field == 0 ? slope : -slope);
	}
	return normalize(curl);
}


vec3 resize_axis(vec3 axis, vec3 fallback, float size) {
	return (axis == vec3(0.0) ? fallback : normalize(axis)) * size;
}


void start() {
	uint seed = hash(NUMBER + uint(1) + RANDOM_SEED);
	Traits traits = draw_traits(seed);
	if (draw_random(seed) > AMOUNT_RATIO) {
		ACTIVE = false;
	}
	CUSTOM = vec4(traits.angle, 0.0, 0.0, traits.lifetime);
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = draw_position(seed);
	TRANSFORM = EMISSION_TRANSFORM * TRANSFORM;
	skip_random(seed, 1); // Initial displacement.
	vec3 velocity = draw_direction(seed) * traits.initial_speed;
	USERDATA1.xyz = (EMISSION_TRANSFORM * vec4(velocity, 0.0)).xyz;
}


void process() {
	uint seed = hash(NUMBER + uint(1) + RANDOM_SEED);
	Traits traits = draw_traits(seed);
	CUSTOM.y = mix(CUSTOM.y + DELTA / LIFETIME, 1.0, INTERPOLATE_TO_END);
	if (CUSTOM.y > CUSTOM.w) {
		ACTIVE = false;
	}
	float age = CUSTOM.y / traits.lifetime;

	vec3 velocity = USERDATA1.xyz + gravity * DELTA;
	float damping = traits.damping * texture(damping_curve, vec2(age)).r;
	if (damping > 0.0) {
		float speed = length(velocity) - damping * DELTA;
		velocity = speed < 0.0 ? vec3(0.0) : normalize(velocity) * speed;
	}
	if (DELTA > 0.0) {
		float influence = traits.turbulence_influence
				* textureLod(turbulence_influence_over_life, vec2(age, 0.0), 0.0).r;
		influence = clamp(influence, 0.0, 1.0);
		float pushed_speed = length(velocity) * (1.0 + (1.0 - influence) * 0.2);
		velocity = mix(velocity, get_drift(TRANSFORM[3].xyz) * pushed_speed, influence);
	}
	USERDATA1.xyz = velocity;

	float speed = length(velocity);
	if (limits_velocity && speed > SMALLEST_LIMITED_SPEED) {
		float limit = abs(texture(velocity_limit_curve, vec2(age)).r);
		velocity = normalize(velocity) * min(speed, limit);
	}
	VELOCITY = velocity;
	TRANSFORM[3].xyz += velocity * DELTA;

	CUSTOM.x = radians(traits.angle + CUSTOM.y * LIFETIME * traits.angular_velocity);
	COLOR = color * texture(color_ramp, vec2(age));
	vec3 size = max(traits.scale * texture(scale_curve, vec2(age)).rgb, SMALLEST_SCALE);
	TRANSFORM[0].xyz = resize_axis(TRANSFORM[0].xyz, AXES[0], size.x);
	TRANSFORM[1].xyz = resize_axis(TRANSFORM[1].xyz, AXES[1], size.y);
	TRANSFORM[2].xyz = resize_axis(TRANSFORM[2].xyz, AXES[2], size.z);
}
