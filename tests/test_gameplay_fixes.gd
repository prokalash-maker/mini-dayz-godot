extends Node2D

func _ready() -> void:
	print("--- Running Gameplay Fixes Test Suite ---")
	test_item_pickup_resolution()
	test_player_death_logic()
	test_building_interior_detection()
	test_door_collision_toggle()
	test_hud_and_game_over()
	test_loot_building_seeding()
	print("--- All Gameplay Fixes Tests Passed! ---")
	get_tree().quit(0)

func test_item_pickup_resolution() -> void:
	print("Test: Item Pickup Resolution...")
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate()
	add_child(player)
	
	# Create an item
	var item: Item = ItemCreator.create_item_from_id(23) # Bandage
	assert(item != null, "Item should be created")
	add_child(item)
	item.global_position = player.global_position
	
	# Test _get_item_from_area
	var ia := item.get_node_or_null("InteractionArea") as Area2D
	assert(ia != null, "InteractionArea should exist on item")
	var resolved_item: Item = player.detection_area._get_item_from_area(ia)
	assert(resolved_item == item, "Should resolve to Item instance")
	
	# Test pickup into inventory
	var picked := player.inventory.put_to_inventory(item)
	assert(picked == true, "Item should be picked up into inventory")
	
	player.queue_free()
	print("  -> PASSED: Item pickup resolution")

func test_player_death_logic() -> void:
	print("Test: Player Death Logic...")
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate()
	add_child(player)
	
	assert(player.is_dead == false, "Player should start alive")
	
	# Inflict lethal damage
	player.take_damage(200.0)
	assert(player.status.health <= 0.0, "Player health should be 0")
	assert(player.is_dead == true, "Player is_dead flag should be true")
	assert(player.is_physics_processing() == false, "Physics processing should be disabled on death")
	assert(player.velocity == Vector2.ZERO, "Velocity should be zero")
	assert(GameState.current_state == GameState.MatchState.GAME_OVER, "GameState should be GAME_OVER")
	
	# Ensure further damage or input is ignored
	player.take_damage(50.0)
	assert(player.is_dead == true, "Player should remain dead")
	
	player.queue_free()
	print("  -> PASSED: Player death logic")

func test_building_interior_detection() -> void:
	print("Test: Building Interior Detection...")
	var building_scene: PackedScene = load("res://environment/building/village_brown.tscn")
	var building: Building = building_scene.instantiate()
	add_child(building)
	
	var interior_area := building.get_node_or_null("%InteriorArea") as Area2D
	assert(interior_area != null, "InteriorArea should exist")
	# Check collision mask includes player layer 1
	assert((interior_area.collision_mask & 1) != 0, "InteriorArea must detect Layer 1 (Player)")
	
	building.queue_free()
	print("  -> PASSED: Building interior detection")

func test_door_collision_toggle() -> void:
	print("Test: Door Collision Toggle...")
	var door_scene: PackedScene = load("res://environment/building/door.tscn")
	var door: Door = door_scene.instantiate()
	add_child(door)
	
	var col := door.get_node_or_null("%Door1") as CollisionShape2D
	assert(col != null, "Door1 CollisionShape2D should exist")
	assert(col.disabled == false, "Door should start closed with collider active")
	
	# Simulate interaction
	var ia := door.get_node_or_null("InteractionArea") as InteractionArea
	assert(ia != null, "InteractionArea should exist on door")
	ia.interact()
	assert(door.is_opened == true, "Door should now be opened")
	
	door.queue_free()
	print("  -> PASSED: Door collision toggle")

func test_hud_and_game_over() -> void:
	print("Test: HUD and GameOver UI...")
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn")
	var hud: HUD = hud_scene.instantiate()
	add_child(hud)
	
	# Emit health update
	EventBus.player_health_changed.emit(50.0, 100.0)
	assert(hud.health_bar.value == 50.0, "Health bar should update to 50")
	
	# Emit bleeding update
	EventBus.player_bleeding_changed.emit(true)
	assert(hud._is_bleeding == true, "Bleeding state should be cached")
	
	var go_scene: PackedScene = load("res://scenes/ui/game_over.tscn")
	var game_over_ui: Control = go_scene.instantiate()
	add_child(game_over_ui)
	assert(game_over_ui.visible == false, "GameOverUI should start hidden")
	
	# Emit game over
	EventBus.game_over.emit("You died from hunger")
	assert(game_over_ui.visible == true, "GameOverUI should become visible on game over")
	assert(game_over_ui.reason_label.text == "You died from hunger", "Reason label should match")
	
	hud.queue_free()
	game_over_ui.queue_free()
	print("  -> PASSED: HUD and GameOver UI")

func test_loot_building_seeding() -> void:
	print("Test: Building Loot Seeding...")
	var loot_sys := LootSystem.new()
	add_child(loot_sys)
	
	var dummy_ground := Node2D.new()
	var locations_root := Node2D.new()
	locations_root.name = "Locations"
	dummy_ground.add_child(locations_root)
	
	var block := Node2D.new()
	var slots := Node2D.new()
	slots.name = "Slots"
	block.add_child(slots)
	locations_root.add_child(block)
	
	var building_scene: PackedScene = load("res://environment/building/village_brown.tscn")
	var building: Building = building_scene.instantiate()
	slots.add_child(building)
	
	var items_container := Node2D.new()
	add_child(items_container)
	
	var spawned_count := loot_sys.populate_building_loot(dummy_ground, items_container)
	assert(spawned_count >= 1, "Should spawn at least 1 item inside building")
	assert(items_container.get_child_count() >= 1, "Items container should have spawned items")
	
	loot_sys.queue_free()
	dummy_ground.queue_free()
	items_container.queue_free()
	print("  -> PASSED: Building loot seeding")
