extends Node

## Automated test suite for Phase 3: World Generation & GameWorld Integration
## Verifies seed determinism, town placement, road network, building generation, and player spawning.

const GameWorldScene := preload("res://scenes/world/game_world.tscn")
const GroundScene := preload("res://environment/ground.tscn")

func _ready() -> void:
	print("========================================")
	print("RUNNING PHASE 3 WORLD GENERATION TESTS")
	print("========================================")
	
	var all_passed := true
	all_passed = test_seed_determinism() and all_passed
	all_passed = test_world_generation_content() and all_passed
	all_passed = test_game_world_integration() and all_passed
	all_passed = test_save_load_world_state() and all_passed
	
	print("========================================")
	if all_passed:
		print("PHASE 3 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 3 TESTS FAILED!")
		get_tree().quit(1)

func test_seed_determinism() -> bool:
	print("\n[TEST 1] Testing procedural generation determinism with fixed seed...")
	var test_seed := 13374242
	
	# Instance 1
	var ground1 = GroundScene.instantiate()
	ground1.map_seed = test_seed
	add_child(ground1)
	
	var towns1: Array = ground1.towns.duplicate()
	var roads_count1: int = ground1.roads.size()
	var locations_count1: int = ground1.locations.size()
	ground1.queue_free()
	
	# Instance 2
	var ground2 = GroundScene.instantiate()
	ground2.map_seed = test_seed
	add_child(ground2)
	
	var towns2: Array = ground2.towns.duplicate()
	var roads_count2: int = ground2.roads.size()
	var locations_count2: int = ground2.locations.size()
	ground2.queue_free()
	
	if towns1.size() != towns2.size():
		printerr("  FAIL: Town count differs between runs with same seed: %d vs %d" % [towns1.size(), towns2.size()])
		return false
		
	for i in range(towns1.size()):
		if towns1[i] != towns2[i]:
			printerr("  FAIL: Town position %d differs with same seed: %s vs %s" % [i, str(towns1[i]), str(towns2[i])])
			return false
			
	if roads_count1 != roads_count2:
		printerr("  FAIL: Roads count differs with same seed: %d vs %d" % [roads_count1, roads_count2])
		return false
		
	# Instance 3 with different seed should produce different layout
	var ground3 = GroundScene.instantiate()
	ground3.map_seed = 99999999
	add_child(ground3)
	var towns3: Array = ground3.towns.duplicate()
	ground3.queue_free()
	
	if towns1 == towns3:
		printerr("  FAIL: Different seeds produced identical town layouts!")
		return false
		
	print("  PASS: World generation is deterministic with identical seeds and variable with different seeds.")
	return true

func test_world_generation_content() -> bool:
	print("\n[TEST 2] Testing world layers, locations, and template instantiations...")
	var ground = GroundScene.instantiate()
	ground.map_seed = 424242
	add_child(ground)
	
	if not ground.has_node("GroundLayer"):
		printerr("  FAIL: Missing GroundLayer in Ground scene")
		ground.queue_free()
		return false
		
	if not ground.has_node("Locations"):
		printerr("  FAIL: Missing Locations root in Ground scene")
		ground.queue_free()
		return false
		
	var loc_count: int = ground.locations.size()
	if loc_count == 0:
		printerr("  FAIL: Zero locations placed on map")
		ground.queue_free()
		return false
		
	var locations_node: Node2D = ground.get_node("Locations")
	var children_count: int = locations_node.get_child_count()
	print("  INFO: Placed %d locations, %d template nodes instantiated" % [loc_count, children_count])
	
	if children_count == 0:
		printerr("  FAIL: No location template instances were added under Locations")
		ground.queue_free()
		return false
		
	ground.queue_free()
	print("  PASS: World content and location templates successfully generated.")
	return true

func test_game_world_integration() -> bool:
	print("\n[TEST 3] Testing GameWorld scene instantiation, player positioning, and camera...")
	var game_world: Node2D = GameWorldScene.instantiate()
	add_child(game_world)
	
	var player_node: Node2D = game_world.get_node_or_null("Entities/Player")
	if not is_instance_valid(player_node):
		printerr("  FAIL: Player node not found under Entities")
		game_world.queue_free()
		return false
		
	# Player position check (within map bounds: 0..28560px)
	var max_map_bound: float = 28.0 * 1020.0
	var pos: Vector2 = player_node.global_position
	print("  INFO: Player spawned at position: ", pos)
	if pos.x <= 0 or pos.x >= max_map_bound or pos.y <= 0 or pos.y >= max_map_bound:
		printerr("  FAIL: Player spawned outside map bounds: %s" % str(pos))
		game_world.queue_free()
		return false
		
	# Check HUD
	var hud_node: Control = game_world.get_node_or_null("CanvasLayer/HUD")
	if not is_instance_valid(hud_node):
		printerr("  FAIL: HUD node not found in GameWorld")
		game_world.queue_free()
		return false
		
	# Check that dev camera was removed from Ground when embedded
	var ground_node: Node2D = game_world.get_node_or_null("Ground")
	if is_instance_valid(ground_node):
		var dev_cam = ground_node.get_node_or_null("DevCamera")
		# In Godot, queue_free() marks it for deletion at end of frame
		if dev_cam and not dev_cam.is_queued_for_deletion():
			printerr("  FAIL: DevCamera was not queued for removal inside GameWorld")
			game_world.queue_free()
			return false
			
	game_world.queue_free()
	print("  PASS: GameWorld integration and player placement verified.")
	return true

func test_save_load_world_state() -> bool:
	print("\n[TEST 4] Testing GameWorld serialization roundtrip...")
	GameState.world_seed = 555777
	GameState.time_survived = 120.0
	
	var game_world: Node2D = GameWorldScene.instantiate()
	add_child(game_world)
	
	var serialized: Dictionary = game_world.serialize()
	if serialized.get("world_seed") != 555777:
		printerr("  FAIL: World seed not preserved in serialize: ", serialized)
		game_world.queue_free()
		return false
		
	GameState.world_seed = 0
	game_world.deserialize(serialized)
	if GameState.world_seed != 555777:
		printerr("  FAIL: World seed not restored in deserialize")
		game_world.queue_free()
		return false
		
	game_world.queue_free()
	print("  PASS: GameWorld state save/load verified.")
	return true
