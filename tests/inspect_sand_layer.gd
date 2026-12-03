extends SceneTree

func _init() -> void:
	var ground_scene: PackedScene = load("res://environment/ground.tscn")
	var ground = ground_scene.instantiate()
	var sand_layer: TileMapLayer = ground.get_node("SandLayer")
	var used_cells = sand_layer.get_used_cells()
	print("SandLayer used cells count: ", used_cells.size())
	if not used_cells.is_empty():
		var min_x = used_cells[0].x
		var max_x = used_cells[0].x
		var min_y = used_cells[0].y
		var max_y = used_cells[0].y
		for c in used_cells:
			min_x = mini(min_x, c.x)
			max_x = maxi(max_x, c.x)
			min_y = mini(min_y, c.y)
			max_y = maxi(max_y, c.y)
		print("SandLayer bounds: (", min_x, ", ", min_y, ") to (", max_x, ", ", max_y, ")")
		print("SandLayer sample tile source and atlas coords: ")
		for i in range(mini(5, used_cells.size())):
			var cell = used_cells[i]
			print("  cell ", cell, " -> source_id: ", sand_layer.get_cell_source_id(cell), " atlas_coords: ", sand_layer.get_cell_atlas_coords(cell), " alt_tile: ", sand_layer.get_cell_alternative_tile(cell))
	
	var water_layer: TileMapLayer = ground.get_node("WaterLayer")
	var water_cells = water_layer.get_used_cells()
	print("WaterLayer used cells count: ", water_cells.size())
	if not water_cells.is_empty():
		var min_x = water_cells[0].x
		var max_x = water_cells[0].x
		var min_y = water_cells[0].y
		var max_y = water_cells[0].y
		for c in water_cells:
			min_x = mini(min_x, c.x)
			max_x = maxi(max_x, c.x)
			min_y = mini(min_y, c.y)
			max_y = maxi(max_y, c.y)
		print("WaterLayer bounds: (", min_x, ", ", min_y, ") to (", max_x, ", ", max_y, ")")
	
	quit(0)
