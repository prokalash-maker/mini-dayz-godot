shader_type canvas_item;

// Silhouette / Outline shader for player walking behind buildings in Mini DayZ
uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 0.95);
uniform vec4 inner_fill_color : source_color = vec4(0.05, 0.1, 0.15, 0.25);
uniform float outline_width : hint_range(0.5, 4.0) = 1.0;

void fragment() {
	vec4 base_col = texture(TEXTURE, UV);
	
	if (base_col.a > 0.1) {
		// Semi-transparent interior fill
		COLOR = inner_fill_color;
	} else {
		// Sample cardinal neighbors for outline detection
		vec2 step = TEXTURE_PIXEL_SIZE * outline_width;
		float max_neighbor_a = 0.0;
		max_neighbor_a = max(max_neighbor_a, texture(TEXTURE, UV + vec2(0.0, -step.y)).a);
		max_neighbor_a = max(max_neighbor_a, texture(TEXTURE, UV + vec2(0.0, step.y)).a);
		max_neighbor_a = max(max_neighbor_a, texture(TEXTURE, UV + vec2(-step.x, 0.0)).a);
		max_neighbor_a = max(max_neighbor_a, texture(TEXTURE, UV + vec2(step.x, 0.0)).a);
		// Diagonals for smoother contour
		max_neighbor_a = max(max_neighbor_a, texture(TEXTURE, UV + vec2(-step.x * 0.7, -step.y * 0.7)).a);
		max_neighbor_a = max(max_neighbor_a, texture(TEXTURE, UV + vec2(step.x * 0.7, -step.y * 0.7)).a);
		max_neighbor_a = max(max_neighbor_a, texture(TEXTURE, UV + vec2(-step.x * 0.7, step.y * 0.7)).a);
		max_neighbor_a = max(max_neighbor_a, texture(TEXTURE, UV + vec2(step.x * 0.7, step.y * 0.7)).a);
		
		if (max_neighbor_a > 0.1) {
			COLOR = outline_color;
		} else {
			COLOR = vec4(0.0);
		}
	}
}
