shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

// Volumetric sunlit god-ray shaft pouring through sunny storefront windows.

uniform vec3 beam_color : source_color = vec3(1.0, 0.93, 0.68);
uniform float intensity : hint_range(0.0, 1.0) = 0.14;

void fragment() {
	float v_fade = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.45);
	float shimmer = 0.82 + 0.18 * sin(UV.x * 16.0 + TIME * 0.75 + UV.y * 5.0);
	float alpha = v_fade * edge_fade * shimmer * intensity;
	ALBEDO = beam_color * alpha;
	ALPHA = alpha;
}
