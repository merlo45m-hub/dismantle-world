shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D palette_texture : source_color, filter_nearest_mipmap;
uniform float window_spacing : hint_range(0.5, 5.0) = 1.5;
uniform float window_size : hint_range(0.1, 1.0) = 0.35;
uniform float lit_window_ratio : hint_range(0.0, 1.0) = 0.65;
uniform float emissive_intensity : hint_range(0.0, 5.0) = 1.8;
uniform vec4 lit_window_color : source_color = vec4(0.96, 0.88, 0.48, 1.0);
uniform vec4 dark_window_color : source_color = vec4(0.12, 0.14, 0.18, 1.0);
uniform vec4 frame_color : source_color = vec4(0.18, 0.20, 0.24, 1.0);
uniform float frame_width : hint_range(0.0, 0.1) = 0.02;
uniform float building_height_scale : hint_range(0.5, 2.0) = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float hash31(vec3 p) {
	p = fract(p * vec3(123.34, 456.21, 789.12));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y * p.z);
}

void fragment() {
	vec3 pos = world_pos * building_height_scale;
	
	// Calculate window grid coordinates
	vec2 uv = pos.xz / window_spacing;
	vec2 floor_uv = pos.xy / window_spacing; // For vertical windows
	
	// Window grid ID
	vec2 grid_id = floor(uv);
	vec2 grid_id_floor = floor(floor_uv);
	vec2 gv = fract(uv);
	vec2 gv_floor = fract(floor_uv);
	
	// Hash for this window cell
	float cell_hash = hash21(grid_id);
	float cell_hash_floor = hash21(grid_id_floor);
	
	// Frame detection
	float frame_x = step(gv.x, frame_width) + step(1.0 - frame_width, gv.x);
	float frame_y = step(gv.y, frame_width) + step(1.0 - frame_width, gv.y);
	float frame_x_floor = step(gv_floor.x, frame_width) + step(1.0 - frame_width, gv_floor.x);
	float frame_y_floor = step(gv_floor.y, frame_width) + step(1.0 - frame_width, gv_floor.y);
	
	float frame = clamp(frame_x + frame_y, 0.0, 1.0);
	float frame_floor = clamp(frame_x_floor + frame_y_floor, 0.0, 1.0);
	
	// Window interior
	float window_x = step(gv.x, window_size + frame_width) - step(gv.x, frame_width);
	float window_y = step(gv.y, window_size + frame_width) - step(gv.y, frame_width);
	float window_x_floor = step(gv_floor.x, window_size + frame_width) - step(gv_floor.x, frame_width);
	float window_y_floor = step(gv_floor.y, window_size + frame_width) - step(gv_floor.y, frame_width);
	
	float window = window_x * window_y;
	float window_floor = window_x_floor * window_y_floor;
	
	// Determine if window is lit
	float lit = step(cell_hash, lit_window_ratio);
	float lit_floor = step(cell_hash_floor, lit_window_ratio);
	
	// Base building color (from palette)
	vec4 palette_color = texture(palette_texture, UV);
	vec3 building_color = palette_color.rgb;
	
	// Frame color
	vec3 frame_col = frame_color.rgb;
	
	// Window color (lit or dark)
	vec3 window_lit = lit_window_color.rgb * emissive_intensity;
	vec3 window_dark = dark_window_color.rgb;
	
	vec3 window_color = mix(window_dark, window_lit, lit);
	vec3 window_color_floor = mix(window_dark, window_lit, lit_floor);
	
	// Combine: frame + window + building
	vec3 col = building_color;
	
	// Vertical facade windows
	col = mix(col, frame_col, frame);
	col = mix(col, window_color, window * (1.0 - frame));
	
	// Horizontal floor windows
	col = mix(col, frame_col, frame_floor);
	col = mix(col, window_color_floor, window_floor * (1.0 - frame_floor));
	
	// Emission for lit windows
	EMISSION = (window_color * window + window_color_floor * window_floor) * 0.15;
	
	ALBEDO = col;
	ROUGHNESS = 0.15;
	METALLIC = 0.85;
}
