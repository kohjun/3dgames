shader_type spatial;

// Animated rubber supermarket checkout conveyor belt with moving tread slats!

uniform float scroll_speed = 0.55;
uniform vec3 belt_base : source_color = vec3(0.16, 0.18, 0.22);
uniform vec3 tread_col : source_color = vec3(0.24, 0.27, 0.33);

void fragment() {
	float v = fract(UV.y * 14.0 - TIME * scroll_speed);
	float slat = smoothstep(0.0, 0.14, v) * (1.0 - smoothstep(0.74, 0.88, v));
	float side_stripe = step(0.90, abs(UV.x * 2.0 - 1.0));
	vec3 col = mix(belt_base, tread_col, slat * 0.55);
	col = mix(col, vec3(0.96, 0.76, 0.22), side_stripe * 0.65);
	ALBEDO = col;
	ROUGHNESS = 0.62;
}
