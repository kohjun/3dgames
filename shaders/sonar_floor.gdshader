shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// LEGS Exclusive Layer-2 Full-Floor Dark Acoustic Vibration Sonar Shader!
// Renders crisp pulsing landmark hums + 12 real-time expanding acoustic ripples (staff footsteps,
// shelf bumps, player steps) + sleek radial foot-motion grid in pitch darkness.

uniform vec3 player_pos = vec3(0.0, 0.0, 0.0);
uniform float doors_open = 0.0;
uniform vec4 pulse_pos_age[12];
uniform vec4 pulse_col_rad[12];

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ring_glow(float dist, float radius, float width) {
	float d = abs(dist - radius);
	return exp(-pow(d / max(width, 0.01), 2.0));
}

vec3 eval_landmark(vec2 xz, vec2 center, vec3 col, float max_r, float speed) {
	float d = length(xz - center);
	if (d > max_r + 1.2) {
		return vec3(0.0);
	}
	float core = smoothstep(0.42, 0.06, d) * (0.78 + 0.22 * sin(TIME * 4.0));
	float acc = core * 1.15;
	for (int i = 0; i < 3; i++) {
		float ph = fract(TIME * speed * 0.34 + float(i) * 0.3333);
		float r = mix(0.28, max_r, ph);
		float fade = (1.0 - ph) * (1.0 - ph);
		acc += ring_glow(d, r, 0.11 + ph * 0.07) * fade * 1.35;
	}
	// Subtle concentric inner hum rings
	float hum = sin(d * 6.5 - TIME * speed * 4.5) * 0.5 + 0.5;
	acc += hum * smoothstep(max_r * 0.72, 0.0, d) * 0.16;
	return col * acc;
}

void fragment() {
	vec2 xz = world_pos.xz;
	vec3 glow = vec3(0.012, 0.010, 0.024);

	// 1. Subtle radial acoustic orientation grid around LEGS's feet (feels walking & turning!)
	float dp = length(xz - player_pos.xz);
	float near_mask = 1.0 - smoothstep(1.2, 6.8, dp);
	vec2 grid_uv = abs(fract(xz * 0.5 - 0.5) - 0.5) / 0.5;
	float gx = smoothstep(0.955, 0.995, 1.0 - min(grid_uv.x, grid_uv.y));
	glow += vec3(0.16, 0.24, 0.40) * gx * near_mask * 0.38;

	// Subtle personal radar halo around LEGS
	glow += vec3(0.24, 0.62, 0.48) * ring_glow(dp, 1.15, 0.06) * 0.32;

	// 2. The 5 permanent Mart Landmark Vibration Emitters
	glow += eval_landmark(xz, vec2(-4.5, -8.8), vec3(0.20, 0.76, 1.00), 3.4, 1.25); // Fridge (Blue)
	glow += eval_landmark(xz, vec2(-1.3, -4.1), vec3(0.18, 0.95, 0.76), 2.9, 1.00); // Center Shelf (Teal)
	glow += eval_landmark(xz, vec2(4.5, -4.1),  vec3(0.76, 0.42, 1.00), 2.9, 1.10); // Low Drinks (Violet)
	glow += eval_landmark(xz, vec2(5.8, 5.0),   vec3(1.00, 0.84, 0.22), 3.4, 1.35); // Checkout Belt (Gold)
	float exit_r = mix(2.7, 5.2, doors_open);
	float exit_spd = mix(0.9, 2.0, doors_open);
	glow += eval_landmark(xz, vec2(0.0, 10.6),  vec3(0.24, 1.00, 0.56), exit_r, exit_spd); // Exit Doors (Emerald)

	// 3. Up to 12 Dynamic Expanding Ripples (Mart Staff Footsteps, Shelf Bumps, Fast Steps)
	for (int i = 0; i < 12; i++) {
		float age = pulse_pos_age[i].w;
		if (age >= 0.0 && age < 1.0) {
			vec2 p_xz = pulse_pos_age[i].xz;
			vec3 p_col = pulse_col_rad[i].rgb;
			float max_r = pulse_col_rad[i].a;
			float d = length(xz - p_xz);
			float r1 = mix(0.18, max_r, age);
			float r2 = mix(0.08, max_r * 0.74, age);
			float fade = pow(1.0 - age, 1.5);
			float wave = ring_glow(d, r1, 0.12 + age * 0.08) * 1.6 + ring_glow(d, r2, 0.09) * 0.65;
			float dot_hit = smoothstep(0.32, 0.05, d) * (1.0 - smoothstep(0.0, 0.35, age)) * 1.1;
			glow += p_col * (wave + dot_hit) * fade;
		}
	}

	ALBEDO = glow;
}
