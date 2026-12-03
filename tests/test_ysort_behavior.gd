extends SceneTree

func _init() -> void:
	print("--- Testing Y-Sort and Z-Index in Godot 4 ---")
	var root_node = Node2D.new()
	root_node.name = "Root"
	root_node.y_sort_enabled = true
	
	var ground = Node2D.new()
	ground.name = "Ground"
	ground.position = Vector2(0, 0)
	ground.y_sort_enabled = false
	
	var tile_layer = Node2D.new()
	tile_layer.name = "TileLayer"
	tile_layer.z_index = 0
	ground.add_child(tile_layer)
	
	var entities = Node2D.new()
	entities.name = "Entities"
	entities.position = Vector2(0, 0)
	entities.y_sort_enabled = true
	
	var player = Node2D.new()
	player.name = "Player"
	player.position = Vector2(100, -50) # Negative Y!
	entities.add_child(player)
	
	root_node.add_child(ground)
	root_node.add_child(entities)
	
	root.add_child(root_node)
	
	print("Setup done. Checking render order...")
	# Let's inspect drawing order or z-indexes
	print("Ground position: ", ground.position, " y_sort: ", ground.y_sort_enabled)
	print("Entities position: ", entities.position, " y_sort: ", entities.y_sort_enabled)
	print("Player position: ", player.position, " global_y: ", player.global_position.y)
	
	quit(0)
