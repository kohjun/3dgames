shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Warm sunlit PEAK / Wind Waker-inspired 2-band stylized cel shader.
// Highlights stay golden-warm while shadows tint soft pastel lavender-blue instead of muddy gray!

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_tex : hint_range(0.0, 1.0) = 0.0;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec3 shadow_tint : source_color = vec3(0.54, 0.52, 0.68);
uniform vec3 rim_color : source_color = vec3(1.0, 0.96, 0.84);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.34;
uniform float roughness_val : hint_range(0.05, 1.0) = 0.48;
uniform vec3 emission_col : source_color = vec3(0.0, 0.0, 0.0);
uniform float emission_str : hint_range(0.0, 4.0) = 0.0;

void fragment() {
	vec3 base = albedo_color.rgb;
	if (use_tex > 0.5) {
		base *= texture(albedo_tex, UV * uv_scale).rgb;
	}
	ALBEDO = base;
	ROUGHNESS = roughness_val;
	EMISSION = emission_col * emission_str;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float cel = smoothstep(-0.06, 0.09, ndl);
	float att = smoothstep(0.06, 0.36, ATTENUATION);
	float lit = cel * att;

	if (LIGHT_IS_DIRECTIONAL) {
		vec3 warm_lit = vec3(1.06, 1.02, 0.96);
		vec3 shade = mix(shadow_tint * 0.45, warm_lit, lit);
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * shade * 0.74;
	} else {
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * cel * ATTENUATION * 0.48;
	}

	// Crisp stylized pill specular highlight
	vec3 half_v = normalize(LIGHT + VIEW);
	float spec = smoothstep(0.92, 0.96, dot(NORMAL, half_v)) * lit;
	SPECULAR_LIGHT += LIGHT_COLOR * spec * (1.0 - roughness_val) * 0.36;

	// Soft golden Fresnel rim highlight (directional sun only so rim never blows out)
	if (LIGHT_IS_DIRECTIONAL) {
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
		DIFFUSE_LIGHT += rim_color * fresnel * rim_strength * (0.20 + 0.80 * lit);
	}
}
