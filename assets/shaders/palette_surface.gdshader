shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D palette_texture : source_color, filter_nearest_mipmap;
uniform float roughness_override = 0.6;
uniform float metallic_override = 0.0;
uniform float emission_strength = 0.0;
uniform vec4 emission_color_override = vec4(0.0, 0.0, 0.0, 0.0);
uniform bool use_palette_emission = false;

varying vec2 palette_uv;

void vertex() {
	VERTEX = VERTEX;
	palette_uv = UV;
}

void fragment() {
	vec4 palette_color = texture(palette_texture, palette_uv);
	
	ALBEDO = palette_color.rgb;
	ALPHA = palette_color.a;
	ROUGHNESS = roughness_override;
	METALLIC = metallic_override;
	
	if (use_palette_emission) {
		EMISSION = emission_color_override.rgb * emission_strength;
	} else if (emission_strength > 0.0) {
		EMISSION = palette_color.rgb * emission_strength;
	}
}
