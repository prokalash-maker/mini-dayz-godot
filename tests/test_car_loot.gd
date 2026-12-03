extends Node

func _ready() -> void:
	print("--- TESTING VEHICLE TRUNK LOOTING & INTERACTION ---")
	
	var loot_system := LootSystem.new()
	add_child(loot_system)
	
	var car_scenes := [
		"res://environment/objects/car_regular.tscn",
		"res://environment/objects/car_hatch.tscn",
		"res://environment/objects/car_police_vert.tscn",
		"res://environment/objects/car_regular_vert.tscn",
		"res://environment/objects/car_van.tscn"
	]
	
	var mock_items_container := Node2D.new()
	mock_items_container.name = "Items"
	mock_items_container.add_to_group("items_container")
	add_child(mock_items_container)
	
	for path in car_scenes:
		var scene: PackedScene = load(path)
		assert(scene != null, "Car scene must load: " + path)
		var car = scene.instantiate() as Vehicle
		assert(car != null, "Car must instantiate as Vehicle: " + path)
		add_child(car)
		
		# Check for SearchableInteraction area
		var interaction_area: SearchableInteraction = null
		for child in car.get_children():
			if child is SearchableInteraction:
				interaction_area = child
				break
		assert(interaction_area != null, "Vehicle must have SearchableInteraction node: " + path)
		
		# Check for CollisionShape2D
		var col_shape: CollisionShape2D = interaction_area.get_node_or_null("CollisionShape2D")
		assert(col_shape != null, "SearchableInteraction must have CollisionShape2D: " + path)
		
		# Check interaction status before looting
		assert(not car.is_opened(), "Vehicle trunk must be closed initially: " + path)
		assert(interaction_area.can_interact(), "Vehicle trunk must be searchable initially: " + path)
		
		# Clean up test car
		car.queue_free()
	
	# Test active interaction & loot drop
	var test_car: Vehicle = load("res://environment/objects/car_regular.tscn").instantiate()
	add_child(test_car)
	var area: SearchableInteraction = null
	for child in test_car.get_children():
		if child is SearchableInteraction:
			area = child
			break
	assert(area != null, "Test car must have SearchableInteraction")
	
	# Trigger interaction
	area.interact()
	assert(test_car.is_opened(), "Car trunk must be open after interaction")
	assert(not area.can_interact(), "Car trunk cannot be searched again once opened")
	
	# Verify items spawned in mock container or world
	var spawned_items: Array[Node] = []
	for child in mock_items_container.get_children():
		if child is Item:
			spawned_items.append(child)
	for child in get_children():
		if child is Item:
			spawned_items.append(child)
	for child in test_car.get_children():
		if child is Item:
			spawned_items.append(child)
			
	print("Looted items from trunk: %d" % spawned_items.size())
	assert(spawned_items.size() > 0, "Looting car trunk must produce at least 1 item!")
	
	print("\nPASS: ALL VEHICLES ARE DELIBERATELY LOOTABLE AND PLAYERS CAN SEARCH TRUNKS!")
	get_tree().quit(0)
