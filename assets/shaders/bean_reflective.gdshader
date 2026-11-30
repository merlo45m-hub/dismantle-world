shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D environment_map : hint_black, filter_linear_mipmap;
uniform float roughness_override : hint_range(0.0, 1.0) = 0.02;
uniform float metallic_override : hint_range(0.0, 1.0) = 1.0;
uniform float fresnel_power : hint_range(1.0, 10.0) = 5.0;
uniform float reflection_intensity : hint_range(0.0, 2.0) = 1.0;

varying vec3 world_normal;
varying vec3 world_pos;
varying vec3 view_dir;

void vertex() {
	VERTEX = VERTEX;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_dir = (CAMERA_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_MATRIX[3].xyz;
}

void fragment() {
	NORMAL = normalize(world_normal);
	vec3 V = normalize(view_dir);
	vec3 R = reflect(-V, NORMAL);
	
	// Sample environment map (cubemap or spherical)
	vec3 env_color = texture(environment_map, R).rgb;
	
	// Fresnel effect - stronger reflection at grazing angles
	float fresnel = pow(1.0 - max(dot(NORMAL, V), 0.0), fresnel_power);
	
	// Base steel color with slight warm tint
	vec3 base_steel = vec3(0.85, 0.85, 0.88);
	
	// Combine reflection with base material
	vec3 reflection = env_color * reflection_intensity;
	vec3 albedo = mix(base_steel, reflection, fresnel * 0.9);
	
	// Add subtle warm glow at concave areas (approximate via normal curvature)
	float concave = smoothstep(-0.5, 0.5, -NORMAL.y) * 0.15;
	albedo += vec3(1.0, 0.82, 0.28) * concave;
	
	ALBEDO = albedo;
	ROUGHNESS = roughness_override;
	METALLIC = metallic_override;
	
	// Emission for concave glow (underside of bean)
	EMISSION = vec3(1.0, 0.82, 0.28) * concave * 0.3;
}
