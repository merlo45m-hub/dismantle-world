shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D environment_map : source_color, hint_default_black, filter_linear_mipmap;
uniform float roughness_override : hint_range(0.0, 1.0) = 0.02;
uniform float metallic_override : hint_range(0.0, 1.0) = 1.0;
uniform float fresnel_power : hint_range(1.0, 10.0) = 5.0;
uniform float reflection_intensity : hint_range(0.0, 2.0) = 1.0;

varying vec3 world_normal;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(world_normal);
	vec3 view_world = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 refl = reflect(-view_world, wn);
	
	// Equirectangular UV projection for 2D environment reflection map (GLES3-safe)
	vec2 env_uv = vec2(
		atan(refl.z, refl.x) / 6.2831853 + 0.5,
		asin(clamp(refl.y, -1.0, 1.0)) / 3.1415926 + 0.5
	);
	vec3 env_color = texture(environment_map, env_uv).rgb;
	
	// Fresnel effect - stronger reflection at grazing angles
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), fresnel_power);
	
	// Base stainless steel color
	vec3 base_steel = vec3(0.85, 0.87, 0.90);
	
	// Combine reflection with base material
	vec3 reflection = env_color * reflection_intensity;
	vec3 albedo = mix(base_steel, reflection, clamp(fresnel * 0.85 + 0.15, 0.0, 1.0));
	
	// Subtle warm golden glow on underside concavity of The Bean
	float concave = smoothstep(-0.5, 0.5, -wn.y) * 0.15;
	albedo += vec3(1.0, 0.82, 0.28) * concave;
	
	ALBEDO = albedo;
	ROUGHNESS = roughness_override;
	METALLIC = metallic_override;
	EMISSION = vec3(1.0, 0.82, 0.28) * concave * 0.35;
}
