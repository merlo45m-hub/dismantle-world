shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D palette_texture : source_color, filter_nearest_mipmap;
uniform float crown_step_height : hint_range(0.5, 5.0) = 2.0;
uniform float crown_step_depth : hint_range(0.1, 2.0) = 0.8;
uniform float gold_intensity : hint_range(0.0, 3.0) = 1.5;
uniform float edge_glow_width : hint_range(0.0, 0.2) = 0.05;
uniform float edge_glow_intensity : hint_range(0.0, 5.0) = 2.5;
uniform vec4 warm_stone_color : source_color = vec4(0.55, 0.45, 0.33, 1.0);
uniform vec4 gold_crown_color : source_color = vec4(0.83, 0.66, 0.23, 1.0);
uniform vec4 gold_edge_color : source_color = vec4(0.91, 0.78, 0.35, 1.0);
uniform float stone_roughness : hint_range(0.0, 1.0) = 0.75;
uniform float gold_roughness : hint_range(0.0, 1.0) = 0.35;
uniform float gold_metallic : hint_range(0.0, 1.0) = 0.85;
uniform float pulsation_speed : hint_range(0.0, 2.0) = 0.3;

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
	vec3 pos = world_pos;
	
	// Determine which crown level this fragment belongs to
	float level = floor(pos.y / crown_step_height);
	float level_progress = fract(pos.y / crown_step_height);
	
	// Crown step geometry - determine if we're on a step face or vertical riser
	// Steps recede inward as they go up
	float step_recession = level * crown_step_depth * 0.1;
	
	// Determine material based on height (stone base -> gold crown)
	float crown_start = 140.0; // Approximate Y where gold crown begins
	float is_crown = step(crown_start, pos.y);
	
	// Stone base material
	vec3 stone_color = vec4(0.55, 0.45, 0.33, 1.0).rgb;
	float stone_r = stone_roughness;
	float stone_m = 0.1;
	
	// Gold crown material
	vec3 gold_color = vec4(0.83, 0.66, 0.23, 1.0).rgb;
	vec3 gold_edge = vec4(0.91, 0.78, 0.35, 1.0).rgb;
	float gold_r = 0.35;
	float gold_m = 0.85;
	
	// Edge detection for gold crown steps
	// Detect vertical edges of each crown step
	float edge_dist = 0.0;
	if (is_crown > 0.5) {
		// Check if we're near a horizontal step edge
		float edge_y = fract(pos.y / crown_step_height);
		edge_dist = min(edge_y, 1.0 - edge_y) / crown_step_height;
	}
	
	// Gold edge glow - pulsating
	float pulse = sin(TIME * pulsation_speed * 6.28) * 0.5 + 0.5;
	float edge_glow = smoothstep(edge_glow_width, 0.0, edge_dist) * pulse * edge_glow_intensity;
	
	// Base color selection
	vec3 base_color = mix(stone_color, gold_color, is_crown);
	float roughness = mix(stone_r, 0.35, is_crown);
	float metallic = mix(stone_m, 0.85, is_crown);
	
	// Add gold edge highlight
	vec3 final_color = base_color;
	if (is_crown > 0.5) {
		// Add edge glow to crown steps
		final_color += gold_edge * edge_glow * gold_intensity;
		
		// Horizontal step face highlight (top of each step)
		float step_top = step(0.95, level_progress);
		final_color += gold_edge * step_top * 0.4 * gold_intensity;
		
		// Vertical riser face (side of step) - slightly darker
		float step_side = step(level_progress, 0.05);
		final_color = mix(final_color, gold_color * 0.7, step_side);
	}
	
	// Subtle window grid on stone base
	if (is_crown < 0.5) {
		vec2 uv = world_pos.xz / 2.0;
		vec2 grid_id = floor(uv);
		vec2 gv = fract(uv);
		float cell_hash = fract(sin(dot(grid_id, vec2(12.34, 56.78))) * 43758.5453);
		float window = step(0.02, gv.x) * step(gv.x, 0.15) * step(0.02, gv.y) * step(gv.y, 0.12);
		if (window > 0.5 && cell_hash < 0.4) {
			final_color = mix(final_color, vec3(0.96, 0.88, 0.48) * 0.6, 0.5);
		}
	}
	
	ALBEDO = final_color;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	
	// Emission for gold crown edges
	EMISSION = gold_edge * edge_glow * 0.5;
}
