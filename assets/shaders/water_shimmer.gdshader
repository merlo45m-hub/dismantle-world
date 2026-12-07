shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.082, 0.098, 0.133, 1.0);
uniform vec4 foam_color : source_color = vec4(0.165, 0.192, 0.259, 1.0);
uniform float wave_speed = 0.85;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float w1 = sin(wpos.x * 0.45 + TIME * wave_speed) * cos(wpos.z * 0.35 - TIME * wave_speed * 0.7);
	float w2 = sin((wpos.x + wpos.z) * 0.25 - TIME * wave_speed * 1.2);
	float shimmer = smoothstep(0.35, 0.95, (w1 + w2) * 0.5 + 0.5);
	ALBEDO = mix(deep_color.rgb, foam_color.rgb, shimmer * 0.55);
	vec3 world_n = normalize(vec3(cos(wpos.x * 0.45 + TIME * wave_speed) * 0.08, 1.0, sin(wpos.z * 0.35 - TIME * wave_speed * 0.7) * 0.08));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	ROUGHNESS = 0.20 - shimmer * 0.06;
	METALLIC = 0.18;
}
