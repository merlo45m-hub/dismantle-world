shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.082, 0.098, 0.133, 1.0);
uniform vec4 alt_color : source_color = vec4(0.118, 0.137, 0.188, 1.0);
uniform vec4 line_color : source_color = vec4(0.165, 0.192, 0.259, 1.0);
uniform float tile_size = 3.0;
uniform float line_width = 0.04;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = world_pos.xz / tile_size;
	vec2 id = floor(uv);
	vec2 gv = fract(uv);
	
	float n = hash21(id);
	vec3 col = mix(base_color.rgb, alt_color.rgb, step(0.45, n));
	col *= 0.92 + 0.14 * hash21(id + vec2(17.0, 9.0));
	
	float edge_x = step(gv.x, line_width) + step(1.0 - line_width, gv.x);
	float edge_y = step(gv.y, line_width) + step(1.0 - line_width, gv.y);
	float seam = clamp(edge_x + edge_y, 0.0, 1.0);
	
	ALBEDO = mix(col, line_color.rgb, seam * 0.65);
	ROUGHNESS = clamp(0.84 + 0.08 * n - seam * 0.12, 0.65, 0.95);
	METALLIC = 0.05 + seam * 0.08;
}
