shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_water : source_color = vec4(0.032, 0.042, 0.062, 1.0);
uniform vec4 gold_reflection : source_color = vec4(0.95, 0.74, 0.34, 1.0);
uniform vec4 silver_reflection : source_color = vec4(0.72, 0.78, 0.88, 1.0);
uniform vec4 cobalt_reflection : source_color = vec4(0.20, 0.42, 0.96, 1.0);
uniform float wave_speed = 1.15;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ripple_a = sin(wpos.z * 2.4 + TIME * wave_speed * 1.4 + sin(wpos.x * 0.6) * 1.5);
	float ripple_b = cos(wpos.z * 4.1 - TIME * wave_speed * 1.9 + wpos.x * 0.35);
	float ripple = (ripple_a + ripple_b) * 0.5;

	// Vertical skyline reflection bands (Wrigley warm gold west, bridge silver center, St. Regis cobalt east)
	float gold_band = exp(-pow((wpos.x + 14.0) * 0.09, 2.0)) + exp(-pow((wpos.x - 6.0) * 0.11, 2.0)) * 0.85;
	float silver_band = exp(-pow((wpos.x + 1.5) * 0.12, 2.0)) + exp(-pow((wpos.x + 26.0) * 0.10, 2.0)) * 0.65;
	float cobalt_band = exp(-pow((wpos.x - 24.0) * 0.10, 2.0));

	float streak = smoothstep(-0.25, 0.85, ripple);
	vec3 refl = gold_reflection.rgb * gold_band * streak * 0.75
		+ silver_reflection.rgb * silver_band * streak * 0.62
		+ cobalt_reflection.rgb * cobalt_band * streak * 0.65;

	ALBEDO = deep_water.rgb + refl * 0.45;
	EMISSION = refl * 0.55;
	vec3 world_n = normalize(vec3(ripple_b * 0.06, 1.0, ripple_a * 0.09));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	ROUGHNESS = clamp(0.14 - streak * 0.06, 0.06, 0.25);
	METALLIC = 0.25;
}
