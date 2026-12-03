extends Node

## Automated test suite for Phase 1: Godot Foundation
## Verifies EventBus, GameState, SaveManager, and InputMap actions.

func _ready() -> void:
	print("========================================")
	print("RUNNING PHASE 1 FOUNDATION TESTS")
	print("========================================")
	
	var all_passed := true
	all_passed = test_input_map() and all_passed
	all_passed = test_event_bus() and all_passed
	all_passed = test_game_state() and all_passed
	all_passed = test_save_manager() and all_passed
	
	print("========================================")
	if all_passed:
		print("PHASE 1 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 1 TESTS FAILED!")
		get_tree().quit(1)

func test_input_map() -> bool:
	print("\n[TEST 1] Verifying InputMap actions...")
	var required_actions := [
		"move_left", "move_right", "move_up", "move_down",
		"attack", "aim", "interact", "reload", "inventory",
		"sprint", "pause_menu",
		"quick_slot_1", "quick_slot_2", "quick_slot_3", "quick_slot_4"
	]
	
	for action in required_actions:
		if not InputMap.has_action(action):
			printerr("  FAIL: InputMap is missing action '%s'" % action)
			return false
		var events := InputMap.action_get_events(action)
		if events.is_empty():
			printerr("  FAIL: Action '%s' has no bound events" % action)
			return false
			
	print("  PASS: All %d required InputMap actions verified with bindings." % required_actions.size())
	return true

func test_event_bus() -> bool:
	print("\n[TEST 2] Verifying EventBus signals...")
	var received_box := {"received": false, "seed": 0}
	var test_cb = func(seed_val: int, diff: int):
		received_box["received"] = true
		received_box["seed"] = seed_val
	
	EventBus.game_started.connect(test_cb)
	EventBus.game_started.emit(99999, GameState.Difficulty.VETERAN)
	EventBus.game_started.disconnect(test_cb)
	
	if not received_box["received"] or received_box["seed"] != 99999:
		printerr("  FAIL: EventBus signal 'game_started' was not received or payload corrupted!")
		return false
		
	print("  PASS: EventBus signal emission and handling verified.")
	return true

func test_game_state() -> bool:
	print("\n[TEST 3] Verifying GameState management...")
	GameState.start_new_game(424242, GameState.Difficulty.VETERAN)
	
	if GameState.current_state != GameState.MatchState.PLAYING:
		printerr("  FAIL: GameState did not transition to PLAYING")
		return false
		
	if GameState.world_seed != 424242:
		printerr("  FAIL: GameState world_seed mismatch (expected 424242, got %d)" % GameState.world_seed)
		return false
		
	if GameState.current_difficulty != GameState.Difficulty.VETERAN:
		printerr("  FAIL: GameState difficulty mismatch")
		return false
		
	var diff_data := GameState.get_difficulty_data()
	if diff_data["name"] != "Veteran" or diff_data["starve_rate"] != 1.75:
		printerr("  FAIL: Incorrect difficulty rates loaded")
		return false
		
	# Test serialization
	GameState.zeds_killed = 15
	GameState.food_eaten = 7
	var serialized := GameState.serialize()
	if serialized["zeds_killed"] != 15 or serialized["food_eaten"] != 7:
		printerr("  FAIL: GameState serialization failed")
		return false
		
	# Test deserialization
	serialized["zeds_killed"] = 99
	GameState.deserialize(serialized)
	if GameState.zeds_killed != 99:
		printerr("  FAIL: GameState deserialization failed")
		return false
		
	print("  PASS: GameState lifecycle, difficulty rates, and serialization verified.")
	return true

func test_save_manager() -> bool:
	print("\n[TEST 4] Verifying SaveManager...")
	var test_save_path := "user://test_foundation_save.json"
	
	# Clean up any leftover test file
	SaveManager.delete_save(test_save_path)
	
	if SaveManager.has_save(test_save_path):
		printerr("  FAIL: Save file should not exist before saving")
		return false
		
	# Setup test state
	GameState.start_new_game(777888, GameState.Difficulty.REGULAR)
	GameState.distance_traveled = 1234.5
	
	# Perform save
	var save_ok := SaveManager.save_game(test_save_path)
	if not save_ok:
		printerr("  FAIL: SaveManager.save_game() returned false")
		return false
		
	if not SaveManager.has_save(test_save_path):
		printerr("  FAIL: Save file was not created on disk")
		return false
		
	# Alter state and load back
	GameState.world_seed = 111111
	GameState.distance_traveled = 0.0
	
	var loaded_dict := SaveManager.load_game(test_save_path)
	if loaded_dict.is_empty():
		printerr("  FAIL: SaveManager.load_game() returned empty dictionary")
		return false
		
	if GameState.world_seed != 777888:
		printerr("  FAIL: Loaded seed expected 777888, got %d" % GameState.world_seed)
		return false
		
	if not is_equal_approx(GameState.distance_traveled, 1234.5):
		printerr("  FAIL: Loaded distance expected ~1234.5, got %f" % GameState.distance_traveled)
		return false
		
	# Clean up
	SaveManager.delete_save(test_save_path)
	if SaveManager.has_save(test_save_path):
		printerr("  FAIL: Failed to delete test save file")
		return false
		
	print("  PASS: SaveManager roundtrip serialization, file IO, and cleanup verified.")
	return true
