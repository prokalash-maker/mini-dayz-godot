extends SceneTree

func _init() -> void:
	print("--- BEGIN TEST USER BUGS ---")
	test_equipping()
	test_door()
	test_beach_layers()
	print("--- END TEST USER BUGS ---")
	quit(0)

func test_equipping() -> void:
	print("\n[TEST 1: EQUIPPING & SPRITES]")
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	var player = player_scene.instantiate()
	root.add_child(player)
	
	print("Initial player visible: ", player.visible)
	var sprites = player.get_node("Sprites")
	print("Sprites visible: ", sprites.visible)
	for i in range(sprites.get_child_count()):
		var child = sprites.get_child(i)
		print("Child ", i, " (", child.name, "): visible=", child.visible, " texture=", child.texture != null, " hframes=", child.hframes, " vframes=", child.vframes, " frame=", child.frame)
	
	# Now let's try putting on tshirt (111) and jeans (114)
	var tshirt = ItemCreator.create_item_from_id(111)
	print("Created tshirt: ", tshirt, " res=", tshirt.resource)
	player.inventory.put_to_inventory(tshirt)
	
	print("After equipping tshirt:")
	print("player visible: ", player.visible, " sprites visible: ", sprites.visible)
	for i in range(sprites.get_child_count()):
		var child = sprites.get_child(i)
		print("  Child ", i, " (", child.name, "): visible=", child.visible, " texture=", child.texture != null, " frame=", child.frame)

	player.queue_free()

func test_door() -> void:
	print("\n[TEST 2: DOORS]")
	var building_scene: PackedScene = load("res://environment/building/village_red.tscn")
	var building = building_scene.instantiate()
	root.add_child(building)
	
	var door = building.get_node_or_null("Door")
	print("Door node: ", door)
	if door:
		print("Door script: ", door.get_script())
		var inter_area = door.get_node_or_null("InteractionArea")
		print("Door interaction area: ", inter_area)
		if inter_area:
			print("  can_interact: ", inter_area.can_interact(), " col_layer: ", inter_area.collision_layer, " col_mask: ", inter_area.collision_mask)
			print("  door is_opened before: ", door.is_opened)
			inter_area.interact()
			print("  door is_opened after interact(): ", door.is_opened)
			inter_area.interact()
			print("  door is_opened after 2nd interact(): ", door.is_opened)
	building.queue_free()

func test_beach_layers() -> void:
	print("\n[TEST 3: GROUND & BEACH LAYERS]")
	var ground_scene: PackedScene = load("res://environment/ground.tscn")
	var ground = ground_scene.instantiate()
	root.add_child(ground)
	
	print("Ground children:")
	for child in ground.get_children():
		print("  Child: ", child.name, " class: ", child.get_class(), " z_index: ", child.z_index if "z_index" in child else "N/A")
		if child is TileMapLayer:
			print("    layer y_sort_enabled: ", child.y_sort_enabled, " z_index: ", child.z_index)
	ground.queue_free()
