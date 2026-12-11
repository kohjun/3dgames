shader_type canvas_item;

// Organic curved Trenchcoat Button-Gap Peephole Vignette for TORSO [2] 1st-person view!
// Replaces flat rectangular UI bars with a warm woven-fabric peephole & subtle breathing sway.

uniform sampler2D fabric_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint_color : source_color = vec4(0.36, 0.27, 0.20, 0.96);
uniform float open_x : hint_range(0.25, 0.9) = 0.78;
uniform float open_y : hint_range(0.25, 0.9) = 0.76;

void fragment() {
	vec2 uv = UV;
	float sway_x = sin(TIME * 1.9) * 0.004;
	float sway_y = cos(TIME * 2.4) * 0.003;

	vec2 d = (uv - vec2(0.5 + sway_x, 0.52 + sway_y)) / vec2(open_x * 0.5, open_y * 0.5);
	// Slightly pinched oval shape like a coat placket button gap
	float dist = length(d * vec2(1.0 + 0.14 * abs(d.y), 1.0));

	float mask = smoothstep(0.92, 1.12, dist);
	float rim = smoothstep(0.86, 0.96, dist) * (1.0 - smoothstep(0.98, 1.10, dist));

	vec3 cloth = texture(fabric_tex, uv * vec2(4.5, 2.8)).rgb * tint_color.rgb;
	// Subtle warm inner stitch & shadow right along the coat opening rim
	cloth = mix(cloth, vec3(0.08, 0.06, 0.05), rim * 0.65);

	COLOR = vec4(cloth, mask * tint_color.a + rim * 0.35);
}
