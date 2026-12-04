shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled,
	shadows_disabled;

// Procedural shapes for the shotgun's muzzle, pellets, smoke and blast. One quad each.
// 0 glow, 1 star flash, 2 streak, 3 flame cone, 4 smoke, 5 ring, 6 ember,
// 7 ground cone wave, 8 scorch, 9 telegraph cone, 10 solid shot ball, 11 ground cracks, 12 cartoon blast.
uniform int shape = 0;
// 0 camera billboard, 1 axis billboard (local X is the axis), 2 use the node transform.
uniform int orient = 0;
uniform vec4 color : source_color = vec4(1.0, 0.55, 0.16, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform float opacity = 1.0;
// 1 adds light (fire, sparks); 0 covers what is behind (smoke, scorch).
uniform float additive : hint_range(0.0, 1.0) = 1.0;
uniform float brightness = 1.0;
// Lifetime 0..1, drives shapes that animate inside the quad.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform float rotation = 0.0;
uniform float cone_half_angle = 0.45;

float hash(vec2 value) {
	return fract(sin(dot(value, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453);
}

float noise(vec2 value) {
	vec2 cell = floor(value);
	vec2 local = fract(value);
	vec2 blend = local * local * (3.0 - 2.0 * local);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), blend.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), blend.x),
		blend.y
	);
}

float fbm(vec2 value) {
	return noise(value) * 0.55 + noise(value * 2.1) * 0.3 + noise(value * 4.3) * 0.15;
}

void vertex() {
	if (orient == 0) {
		float angle_cos = cos(rotation);
		float angle_sin = sin(rotation);
		VERTEX.xy = mat2(vec2(angle_cos, angle_sin), vec2(-angle_sin, angle_cos)) * VERTEX.xy;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
			MODEL_MATRIX[3]
		);
	} else if (orient == 1) {
		// Turn the quad around its own axis so the streak always faces the camera.
		vec3 axis = MODEL_MATRIX[0].xyz;
		vec3 center = MODEL_MATRIX[3].xyz;
		vec3 to_camera = normalize(CAMERA_POSITION_WORLD - center);
		vec3 side = cross(normalize(axis), to_camera);
		if (dot(side, side) < 0.000001) {
			side = vec3(0.0, 1.0, 0.0);
		}
		side = normalize(side) * length(MODEL_MATRIX[1].xyz);
		vec3 facing = normalize(cross(axis, side));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(axis, 0.0), vec4(side, 0.0), vec4(facing, 0.0), vec4(center, 1.0)
		);
	}
}

// A fat molten ball: ink rim, white-hot front, dark trailing side and a thin heat halo.
// Local +X is the direction of flight. Returns premultiplied colour and coverage.
vec4 shot_ball(vec2 p, float radius) {
	float body = 1.0 - smoothstep(0.58, 0.63, radius);
	float rim = 1.0 - smoothstep(0.74, 0.8, radius);
	float heat = length(p - vec2(0.2, 0.0));
	vec3 surface = mix(core_color.rgb, color.rgb, smoothstep(0.08, 0.42, heat));
	surface = mix(surface, color.rgb * vec3(0.55, 0.2, 0.16), smoothstep(0.12, -0.55, p.x));
	surface = mix(surface, vec3(1.0), 1.0 - smoothstep(0.07, 0.15, length(p - vec2(0.12, -0.27))));
	vec3 solid = mix(vec3(0.12, 0.03, 0.02), surface * brightness, body);
	float halo = exp(-pow((radius - 0.82) / 0.09, 2.0)) * (1.0 - rim) * 0.8;
	halo *= 1.0 - smoothstep(0.92, 1.0, radius);
	return vec4(solid * rim + color.rgb * halo * brightness, rim) * opacity;
}

// Inked cartoon explosion: a lumpy cloud banded white, yellow, orange and red around its
// heart that cools to soot and tears into holes. Opaque, so it reads on bright sand.
vec4 cartoon_blast(vec2 p, float radius) {
	float angle = atan(p.y, p.x);
	float grain = fbm(p * 2.7 + vec2(seed, -progress * 1.4));
	float lumps = fbm(vec2(angle * 2.6, seed + progress));
	float edge = radius + (grain - 0.5) * 0.45 + (lumps - 0.5) * 0.3;
	float size = mix(0.45, 0.82, 1.0 - pow(1.0 - progress, 3.0));
	float body = 1.0 - smoothstep(size - 0.02, size + 0.01, edge);
	float rim = 1.0 - smoothstep(size + 0.05, size + 0.08, edge);
	rim *= 1.0 - smoothstep(0.93, 1.0, radius);
	float heat = (size - edge) / size + (grain - 0.5) * 0.7 - progress * 0.95 + 0.12;
	vec3 fill = vec3(0.22, 0.11, 0.1);
	fill = mix(fill, vec3(0.72, 0.09, 0.03), smoothstep(-0.2, -0.16, heat));
	fill = mix(fill, vec3(1.0, 0.34, 0.02), smoothstep(0.05, 0.09, heat));
	fill = mix(fill, vec3(1.0, 0.74, 0.06), smoothstep(0.3, 0.34, heat));
	fill = mix(fill, vec3(1.0, 0.97, 0.8), smoothstep(0.54, 0.58, heat));
	float holes = fbm(p * 3.4 - vec2(seed * 2.0));
	float alive = smoothstep(progress * 1.5 - 0.72, progress * 1.5 - 0.68, holes);
	float cover = rim * alive * opacity;
	return vec4(mix(vec3(0.13, 0.03, 0.02), fill * brightness, body) * cover, cover);
}

// Jagged fissures bursting from the centre of a ground quad.
float cracks(vec2 p, float radius) {
	float angle = atan(p.y, p.x);
	float bent = angle + (fbm(vec2(radius * 7.0, angle * 2.0)) - 0.5) * 0.55;
	float rays = abs(sin(bent * 4.5 + seed));
	float width = 0.22 * (1.0 - radius);
	float reach = 0.55 + 0.45 * noise(vec2(floor(bent * 1.43 + seed), seed));
	float line = (1.0 - smoothstep(width * 0.4, width + 0.001, rays)) * step(radius, reach);
	float hub = 1.0 - smoothstep(0.08, 0.2, radius + (bent - angle) * 0.15);
	return clamp(line + hub, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float glow = 0.0;
	float core = 0.0;
	if (shape == 0) {
		glow = exp(-dot(p, p) * 3.5);
		core = exp(-dot(p, p) * 22.0);
	} else if (shape == 1) {
		float angle = atan(p.y, p.x);
		float jag = noise(vec2(angle * 2.3, seed)) * 0.6 + 0.4;
		float rays = pow(abs(cos(angle * 4.0 + seed)), 18.0) * jag;
		rays += pow(abs(cos(angle * 3.0 + seed * 2.0 + 0.6)), 30.0) * 0.7;
		glow = rays * pow(max(0.0, 1.0 - radius), 1.4) + exp(-dot(p, p) * 5.0) * 0.6;
		core = exp(-dot(p, p) * 30.0) * 1.6;
	} else if (shape == 2) {
		// UV.x runs tail to head along the axis.
		float along = UV.x;
		float across = p.y;
		float body = smoothstep(0.0, 0.75, along) * (1.0 - smoothstep(0.93, 1.0, along));
		glow = exp(-across * across * 6.0) * body * 0.7;
		core = exp(-across * across * 70.0) * body * pow(along, 1.6) * 1.4;
	} else if (shape == 3) {
		float along = UV.x;
		float width = mix(0.18, 1.0, pow(along, 0.7));
		float flicker = fbm(vec2(along * 6.0 - progress * 9.0, p.y * 3.0)) * 0.55 + 0.6;
		float side = abs(p.y) / width;
		float body = 1.0 - smoothstep(0.25 * flicker, 1.0 * flicker, side);
		float ends = smoothstep(0.0, 0.06, along) * (1.0 - smoothstep(0.45, 1.0, along));
		glow = body * ends;
		core = (1.0 - smoothstep(0.0, 0.45, side)) * (1.0 - smoothstep(0.05, 0.5, along)) * 1.3;
	} else if (shape == 4) {
		float puff = fbm(p * 2.2 + vec2(seed, progress * 1.5));
		float edge = radius + (puff - 0.5) * 0.55;
		glow = (1.0 - smoothstep(0.35, 0.95, edge)) * (0.55 + puff * 0.45);
	} else if (shape == 5) {
		float front = mix(0.15, 0.97, sqrt(progress));
		float ring_distance = (radius - front) / mix(0.05, 0.12, progress);
		glow = exp(-ring_distance * ring_distance) * (1.0 - progress);
		core = exp(-ring_distance * ring_distance * 6.0) * (1.0 - progress) * 0.8;
	} else if (shape == 6) {
		glow = exp(-dot(p, p) * 7.0);
		core = exp(-dot(p, p) * 40.0) * 1.5;
	} else if (shape >= 7 && shape <= 9) {
		// Flat cone fanning along local +X from the quad's centre.
		float angle = abs(atan(p.y, p.x));
		float inside = 1.0 - smoothstep(cone_half_angle - 0.05, cone_half_angle + 0.04, angle);
		inside *= step(0.0, p.x) * (1.0 - smoothstep(0.9, 1.0, radius));
		if (shape == 8) {
			float blot = fbm(p * 3.0 + vec2(seed));
			float edge = smoothstep(0.98, 0.45, radius + (blot - 0.5) * 0.5);
			float soft = 1.0 - smoothstep(cone_half_angle - 0.2, cone_half_angle + 0.1, angle);
			glow = edge * soft * step(0.0, p.x + 0.08) * (0.55 + blot * 0.45);
		} else if (shape == 7) {
			float front = mix(0.05, 1.0, 1.0 - pow(1.0 - progress, 2.5));
			float band = (radius - front) / 0.1;
			float streaks = noise(vec2(angle * 26.0, seed)) * 0.6 + 0.4;
			float trail = smoothstep(front, front - 0.6, radius) * (radius / max(front, 0.01));
			glow = (exp(-band * band) * 1.4 + trail * 0.8 * streaks) * inside;
			glow *= 1.0 - smoothstep(0.55, 1.0, progress);
			core = exp(-band * band * 5.0) * inside * (1.0 - progress) * streaks;
		} else {
			float sweep = fract(TIME * 1.6 + seed);
			float pulse = exp(-pow((radius - sweep) / 0.08, 2.0)) * 0.6;
			float edge = smoothstep(cone_half_angle - 0.09, cone_half_angle, angle) * inside;
			float outer = smoothstep(0.84, 0.92, radius) * inside;
			glow = (0.18 + pulse + edge * 0.9 + outer * 0.9) * inside * (0.4 + progress * 0.6);
			core = (edge + outer) * progress * 0.4;
		}
	}
	if (shape == 11) {
		// The fissures glow hot first, then cool to the quad's dark colour.
		float fissure = cracks(p, radius);
		core = fissure * (1.0 - smoothstep(0.1, 0.75, progress));
		glow = fissure - core;
	}
	vec3 tint = mix(color.rgb, core_color.rgb, clamp(core, 0.0, 1.0)) * brightness;
	float amount = clamp((glow + core) * opacity * COLOR.a, 0.0, 1.0) * color.a;
	// Premultiplied output: zero alpha adds light; full alpha covers the background.
	ALBEDO = tint * amount;
	ALPHA = amount * (1.0 - additive);
	if (shape == 10) {
		vec4 ball = shot_ball(p, radius);
		ALBEDO = ball.rgb;
		ALPHA = ball.a;
	}
	if (shape == 12) {
		vec4 blast = cartoon_blast(p, radius);
		ALBEDO = blast.rgb;
		ALPHA = blast.a;
	}
}
