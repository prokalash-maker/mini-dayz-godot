extends Node

func _ready() -> void:
	var f = FileAccess.open("res://debug_diag.txt", FileAccess.WRITE)
	f.store_line("=== DIAGNOSTICS START ===")
	
	# Test 1: Player spawning and starter equipment
	var p_scene = load("res://character/player/player.tscn")
	var player = p_scene.instantiate()
	add_child(player)
	
	f.store_line("[Player Initial State]")
	f.store_line("Player visible: " + str(player.visible))
	f.store_line("Player z_index: " + str(player.z_index))
	var sprites = player.get_node("Sprites")
	f.store_line("Sprites visible: " + str(sprites.visible))
	f.store_line("Sprites z_index: " + str(sprites.z_index))
	for i in range(sprites.get_child_count()):
		var c = sprites.get_child(i)
		f.store_line("  Sprite " + str(i) + " (" + c.name + "): visible=" + str(c.visible) + " tex=" + str(c.texture != null) + " frame=" + str(c.frame))
	
	var clothes_slot = player.inventory.equipment_slots[PlayerInventory.EquipmentType.CLOTHES]
	var pants_slot = player.inventory.equipment_slots[PlayerInventory.EquipmentType.PANTS]
	f.store_line("Clothes slot item: " + str(clothes_slot.get_item_name() if clothes_slot else "NULL"))
	f.store_line("Pants slot item: " + str(pants_slot.get_item_name() if pants_slot else "NULL"))
	
	# Test 2: Equipping items and checking player visibility
	f.store_line("\n[Testing Equipping Other Gear]")
	var jacket = ItemCreator.create_item_from_id(102) # jacket
	player.inventory.put_to_inventory(jacket)
	f.store_line("After equipping jacket (id 102):")
	f.store_line("  Player visible: " + str(player.visible) + " Sprites visible: " + str(sprites.visible))
	for i in range(sprites.get_child_count()):
		var c = sprites.get_child(i)
		f.store_line("  Sprite " + str(i) + " (" + c.name + "): visible=" + str(c.visible) + " tex=" + str(c.texture != null) + " tex_path=" + (c.texture.resource_path if c.texture else "none"))

	var backpack = ItemCreator.create_item_from_id(145) # hunter backpack
	player.inventory.put_to_inventory(backpack)
	f.store_line("After equipping backpack (id 145):")
	for i in range(sprites.get_child_count()):
		var c = sprites.get_child(i)
		f.store_line("  Sprite " + str(i) + " (" + c.name + "): visible=" + str(c.visible) + " tex=" + str(c.texture != null) + " tex_path=" + (c.texture.resource_path if c.texture else "none"))

	# Test 3: Door interaction
	f.store_line("\n[Testing Door]")
	var building_scene = load("res://environment/building/village_red.tscn")
	var building = building_scene.instantiate()
	add_child(building)
	var door = building.get_node("Door")
	var door_area = door.get_node("InteractionArea")
	f.store_line("Door is_opened before: " + str(door.is_opened))
	door_area.interact()
	f.store_line("Door is_opened after interact(): " + str(door.is_opened))

	# Test 4: GameWorld and Ground layers (Beach)
	f.store_line("\n[Testing GameWorld and Ground]")
	var gw_scene = load("res://scenes/world/game_world.tscn")
	var gw = gw_scene.instantiate()
	add_child(gw)
	
	var ground = gw.get_node("Ground")
	var entities = gw.get_node("Entities")
	var gw_player = entities.get_node("Player")
	f.store_line("Ground z_index: " + str(ground.z_index) + " y_sort: " + str(ground.y_sort_enabled))
	for child in ground.get_children():
		if child is TileMapLayer:
			f.store_line("  TileMapLayer " + child.name + ": z_index=" + str(child.z_index) + " y_sort=" + str(child.y_sort_enabled))
	f.store_line("Entities z_index: " + str(entities.z_index) + " y_sort: " + str(entities.y_sort_enabled))
	f.store_line("Player z_index: " + str(gw_player.z_index) + " y_sort: " + str(gw_player.y_sort_enabled))
	
	f.store_line("=== DIAGNOSTICS END ===")
	f.close()
	get_tree().quit(0)
