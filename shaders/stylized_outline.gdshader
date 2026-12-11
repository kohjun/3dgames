shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

// PEAK & BOMBANANA!-inspired Screen-Space Depth + Normal Sobel Ink Outline & Warm Sunlit Grading.
// Attached to a full-screen 2x2 QuadMesh child of Camera3D (Layer 1).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;

uniform vec3 outline_color : source_color = vec3(0.14, 0.10, 0.08);
uniform float outline_opacity : hint_range(0.0, 1.0) = 0.82;
uniform float depth_threshold : hint_range(0.01, 2.0) = 0.18;
uniform float normal_threshold : hint_range(0.05, 2.0) = 0.42;
uniform float sky_cutoff : hint_range(10.0, 120.0) = 44.0;
uniform float vibrance : hint_range(0.8, 1.4) = 1.12;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.16;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float get_linear_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 ndc = vec4(uv * 2.0 - 1.0, d, 1.0);
	vec4 view = inv_proj * ndc;
	return -view.z / max(abs(view.w), 0.00001);
}

vec3 get_normal(vec2 uv) {
	return normalize(texture(normal_tex, uv).xyz * 2.0 - 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 col = texture(screen_tex, uv).rgb;

	float d_c = get_linear_depth(uv, INV_PROJECTION_MATRIX);
	float edge = 0.0;

	if (d_c < sky_cutoff && d_c > 0.05) {
		float d_l = get_linear_depth(uv + vec2(-px.x, 0.0), INV_PROJECTION_MATRIX);
		float d_r = get_linear_depth(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
		float d_u = get_linear_depth(uv + vec2(0.0, -px.y), INV_PROJECTION_MATRIX);
		float d_d = get_linear_depth(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);

		float depth_diff = (abs(d_l - d_c) + abs(d_r - d_c) + abs(d_u - d_c) + abs(d_d - d_c)) / max(d_c, 0.6);
		float depth_edge = smoothstep(depth_threshold * 0.55, depth_threshold * 1.45, depth_diff);

		vec3 n_c = get_normal(uv);
		vec3 n_l = get_normal(uv + vec2(-px.x, 0.0));
		vec3 n_r = get_normal(uv + vec2(px.x, 0.0));
		vec3 n_u = get_normal(uv + vec2(0.0, -px.y));
		vec3 n_d = get_normal(uv + vec2(0.0, px.y));

		float norm_diff = length(n_l - n_c) + length(n_r - n_c) + length(n_u - n_c) + length(n_d - n_c);
		float norm_edge = smoothstep(normal_threshold * 0.7, normal_threshold * 1.5, norm_diff);

		float dist_fade = 1.0 - smoothstep(18.0, sky_cutoff, d_c);
		edge = clamp(max(depth_edge, norm_edge * 0.72), 0.0, 1.0) * dist_fade;
	}

	// Warm PEAK-style color vibrance lift + subtle sunlit edge framing
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, vibrance);
	col *= vec3(1.02, 1.00, 0.97);

	// Blend crisp cartoon ink outline
	col = mix(col, outline_color, edge * outline_opacity);

	// Gentle warm vignette
	vec2 centered = uv - vec2(0.5);
	float vig = smoothstep(0.36, 0.88, length(centered));
	col *= 1.0 - vig * vignette_strength;

	ALBEDO = col;
}
