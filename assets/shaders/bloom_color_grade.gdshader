shader_type compositor;

uniform float bloom_threshold = 0.85;
uniform float bloom_intensity = 0.45;
uniform float bloom_radius = 6.0;
uniform int bloom_iterations = 5;

uniform float exposure = 1.0;
uniform float contrast = 1.05;
uniform float saturation = 1.1;
uniform vec3 color_grade_lift = vec3(0.0, 0.0, 0.0);
uniform vec3 color_grade_gamma = vec3(1.0, 1.0, 1.0);
uniform vec3 color_grade_gain = vec3(1.0, 1.0, 1.0);
uniform float vignette_strength = 0.15;
uniform float vignette_radius = 0.85;
uniform float vignette_softness = 0.35;

varying vec2 screen_uv;

void fragment() {
	vec3 color = TEXTURE(SCREEN_TEXTURE, SCREEN_UV).rgb;
	
	// Bloom extraction - isolate bright areas
	vec3 bloom_color = color - vec3(bloom_threshold);
	bloom_color = max(bloom_color, 0.0);
	
	// Simple bloom blur (in practice, use multi-pass)
	vec3 blurred_bloom = bloom_color;
	for (int i = 0; i < bloom_iterations; i++) {
		float offset = float(i + 1) * bloom_radius / float(bloom_iterations) / 512.0;
		blurred_bloom += TEXTURE(SCREEN_TEXTURE, SCREEN_UV + vec2(offset, 0.0)).rgb * 0.15;
		blurred_bloom += TEXTURE(SCREEN_TEXTURE, SCREEN_UV - vec2(offset, 0.0)).rgb * 0.15;
		blurred_bloom += TEXTURE(SCREEN_TEXTURE, SCREEN_UV + vec2(0.0, offset)).rgb * 0.15;
		blurred_bloom += TEXTURE(SCREEN_TEXTURE, SCREEN_UV - vec2(0.0, offset)).rgb * 0.15;
	}
	
	// Combine bloom
	color += blurred_bloom * bloom_intensity * (1.0 / float(bloom_iterations * 4 + 1));
	
	// Exposure
	color *= exposure;
	
	// Color grading - lift/gamma/gain
	color = (color + color_grade_lift) * color_grade_gain;
	color = pow(max(color, 0.0), color_grade_gamma);
	color = color * color_grade_gain;
	
	// Contrast
	color = mix(vec3(0.5), color, contrast);
	
	// Saturation
	float luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
	color = mix(vec3(luminance), color, saturation);
	
	// Vignette
	vec2 center = SCREEN_UV - 0.5;
	float dist = length(center) / vignette_radius;
	float vignette = smoothstep(1.0, 1.0 - vignette_softness, dist);
	color *= mix(1.0, 1.0 - vignette_strength, vignette);
	
	// ACES tone mapping (approximate)
	color = color / (color + vec3(1.0));
	color = pow(color, vec3(1.0 / 2.2));
	
	COLOR = vec4(color, 1.0);
}
