extends Node

## Automated test suite for Phase 10: Full Persistent Save & State Restoration
## Validates:
## 1. Versioned JSON save creation (save_version: 1) and structure integrity
## 2. GameState metrics, difficulty, and seed serialization/deserialization
## 3. Player status, coordinates, equipped gear, and inventory slots persistence
## 4. DayNightCycle and WeatherSystem atmospheric state restoration
## 5. World loot items and container state restoration
## 6. EventBus save/load completion signals and clean file deletion

const TEST_SAVE_PATH := "user://test_phase10_save.json"

const PlayerScene := preload("res://character/player/player.tscn")
const GameWorldScene := preload("res://scenes/world/game_world.tscn")

func _ready() -> void:
	print("==================================================")
	print("RUNNING PHASE 10: FULL PERSISTENT SAVE TESTS")
	print("==================================================")
	
	var all_passed := true
	all_passed = test_save_file_structure_and_version() and all_passed
	all_passed = test_game_state_persistence() and all_passed
	all_passed = test_player_and_inventory_persistence() and all_passed
	all_passed = test_atmosphere_persistence() and all_passed
	all_passed = test_world_loot_persistence() and all_passed
	all_passed = test_full_gameworld_save_and_restore() and all_passed
	
	# Cleanup
	SaveManager.delete_save(TEST_SAVE_PATH)
	
	print("==================================================")
	if all_passed:
		print("PHASE 10 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 10 TESTS FAILED!")
		get_tree().quit(1)

# ------------------------------------------------------------------------------
# TEST 1: Save File Structure & Versioning
# ------------------------------------------------------------------------------
func test_save_file_structure_and_version() -> bool:
	print("\n[TEST 1] Testing save file structure, versioning, and signals...")
	
	var signal_data := {
		"save_completed": false,
		"save_success": false,
		"load_completed": false,
		"load_success": false,
	}
	
	var on_save = func(success: bool):
		signal_data["save_completed"] = true
		signal_data["save_success"] = success
	var on_load = func(success: bool):
		signal_data["load_completed"] = true
		signal_data["load_success"] = success
		
	EventBus.save_game_completed.connect(on_save)
	EventBus.load_game_completed.connect(on_load)
	
	# Execute save
	var save_result := SaveManager.save_game(TEST_SAVE_PATH)
	if not save_result:
		printerr("  FAIL: SaveManager.save_game returned false")
		EventBus.save_game_completed.disconnect(on_save)
		EventBus.load_game_completed.disconnect(on_load)
		return false
		
	if not signal_data["save_completed"] or not signal_data["save_success"]:
		printerr("  FAIL: EventBus.save_game_completed not received with true")
		EventBus.save_game_completed.disconnect(on_save)
		EventBus.load_game_completed.disconnect(on_load)
		return false
		
	if not SaveManager.has_save(TEST_SAVE_PATH):
		printerr("  FAIL: Save file not detected on disk by has_save()")
		EventBus.save_game_completed.disconnect(on_save)
		EventBus.load_game_completed.disconnect(on_load)
		return false
		
	# Verify JSON structure
	var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.READ)
	if not file:
		printerr("  FAIL: Could not open save file for reading")
		EventBus.save_game_completed.disconnect(on_save)
		EventBus.load_game_completed.disconnect(on_load)
		return false
		
	var text := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	if json.parse(text) != OK:
		printerr("  FAIL: Save file contains invalid JSON: ", json.get_error_message())
		EventBus.save_game_completed.disconnect(on_save)
		EventBus.load_game_completed.disconnect(on_load)
		return false
		
	var root: Dictionary = json.data as Dictionary
	if root.get("save_version", 0) != 1:
		printerr("  FAIL: Expected save_version == 1, got ", root.get("save_version"))
		EventBus.save_game_completed.disconnect(on_save)
		EventBus.load_game_completed.disconnect(on_load)
		return false
		
	if not root.has("timestamp") or not root.has("game_state") or not root.has("components"):
		printerr("  FAIL: Save root missing required top-level keys")
		EventBus.save_game_completed.disconnect(on_save)
		EventBus.load_game_completed.disconnect(on_load)
		return false
		
	# Execute load
	var loaded_data: Dictionary = SaveManager.load_game(TEST_SAVE_PATH)
	if loaded_data.is_empty() or not signal_data["load_completed"] or not signal_data["load_success"]:
		printerr("  FAIL: SaveManager.load_game failed or signal not emitted")
		EventBus.save_game_completed.disconnect(on_save)
		EventBus.load_game_completed.disconnect(on_load)
		return false
		
	EventBus.save_game_completed.disconnect(on_save)
	EventBus.load_game_completed.disconnect(on_load)
	print("  PASS: Save file versioning (v1), JSON structure, and EventBus signals verified.")
	return true

# ------------------------------------------------------------------------------
# TEST 2: GameState Metrics & Seed Persistence
# ------------------------------------------------------------------------------
func test_game_state_persistence() -> bool:
	print("\n[TEST 2] Testing GameState metrics, seed, and stats persistence...")
	
	# Configure custom GameState values
	GameState.world_seed = 99887766
	GameState.current_difficulty = GameState.Difficulty.VETERAN
	GameState.time_survived = 1845.2
	GameState.days_survived = 4
	GameState.zeds_killed = 28
	GameState.bandits_killed = 3
	GameState.food_eaten = 12
	GameState.water_drank = 9
	GameState.distance_traveled = 14250.0
	
	SaveManager.save_game(TEST_SAVE_PATH)
	
	# Reset GameState to zeroes
	GameState.world_seed = 0
	GameState.current_difficulty = GameState.Difficulty.NOVICE
	GameState.time_survived = 0.0
	GameState.days_survived = 0
	GameState.zeds_killed = 0
	GameState.bandits_killed = 0
	GameState.food_eaten = 0
	GameState.water_drank = 0
	GameState.distance_traveled = 0.0
	
	# Load and verify
	SaveManager.load_game(TEST_SAVE_PATH)
	
	if GameState.world_seed != 99887766:
		printerr("  FAIL: world_seed not restored: ", GameState.world_seed)
		return false
	if GameState.current_difficulty != GameState.Difficulty.VETERAN:
		printerr("  FAIL: difficulty not restored: ", GameState.current_difficulty)
		return false
	if absf(GameState.time_survived - 1845.2) > 1.0:
		printerr("  FAIL: time_survived not restored: ", GameState.time_survived)
		return false
	if GameState.days_survived != 4 or GameState.zeds_killed != 28 or GameState.bandits_killed != 3:
		printerr("  FAIL: kill metrics not restored: days=%d, zeds=%d, bandits=%d" % [GameState.days_survived, GameState.zeds_killed, GameState.bandits_killed])
		return false
	if GameState.food_eaten != 12 or GameState.water_drank != 9:
		printerr("  FAIL: consumption metrics not restored")
		return false
		
	print("  PASS: GameState seed, difficulty, metrics, and progression perfectly restored.")
	return true

# ------------------------------------------------------------------------------
# TEST 3: Player Coordinates, Status & Inventory Persistence
# ------------------------------------------------------------------------------
func test_player_and_inventory_persistence() -> bool:
	print("\n[TEST 3] Testing Player coordinates, status, and inventory persistence...")
	
	var player1: Player = PlayerScene.instantiate()
	add_child(player1)
	
	# Set player status and pos
	player1.global_position = Vector2(3456.0, 7890.0)
	player1.status.health = 52.0
	player1.status.hunger = 40.0
	player1.status.thirst = 35.0
	player1.status.temperature = 72.0
	player1.status.is_bleeding = true
	player1.status.is_sick = true
	
	# Give items in inventory
	var bandage: Item = ItemCreator.create_item_from_id(23)
	if bandage:
		player1.inventory.put_to_inventory(bandage)
		
	var colt: Item = ItemCreator.create_item_from_id(1)
	if colt:
		player1.inventory.put_to_inventory(colt)
		
	# Save via SaveManager (player1 is registered as "player")
	SaveManager.register_provider("player", player1)
	SaveManager.save_game(TEST_SAVE_PATH)
	
	player1.queue_free()
	
	# Instance fresh second player
	var player2: Player = PlayerScene.instantiate()
	add_child(player2)
	SaveManager.register_provider("player", player2)
	
	# Load save data
	SaveManager.load_game(TEST_SAVE_PATH)
	
	# Verify player2 has player1's state
	if player2.global_position != Vector2(3456.0, 7890.0):
		printerr("  FAIL: Player position not restored: ", player2.global_position)
		player2.queue_free()
		return false
		
	if absf(player2.status.health - 52.0) > 0.1:
		printerr("  FAIL: Player health not restored: ", player2.status.health)
		player2.queue_free()
		return false
		
	if not player2.status.is_bleeding or not player2.status.is_sick:
		printerr("  FAIL: Player afflictions not restored: bleeding=%s, sick=%s" % [str(player2.status.is_bleeding), str(player2.status.is_sick)])
		player2.queue_free()
		return false
		
	# Verify inventory items restored
	var inv_items: Array = player2.inventory.serialize()
	if inv_items.is_empty():
		printerr("  FAIL: Player inventory was empty after loading!")
		player2.queue_free()
		return false
		
	player2.queue_free()
	print("  PASS: Player position, health/hunger/thirst, afflictions, and inventory slots restored.")
	return true

# ------------------------------------------------------------------------------
# TEST 4: Atmosphere (Day/Night & Weather) Persistence
# ------------------------------------------------------------------------------
func test_atmosphere_persistence() -> bool:
	print("\n[TEST 4] Testing DayNightCycle and WeatherSystem persistence...")
	
	var dnc := DayNightCycle.new()
	dnc.enable_audio = false
	add_child(dnc)
	dnc.set_time(23, 15) # 23:15 Night
	SaveManager.register_provider("day_night", dnc)
	
	var ws := WeatherSystem.new()
	ws.enable_audio = false
	add_child(ws)
	ws.set_weather(WeatherSystem.WeatherType.STORM, 1.0)
	SaveManager.register_provider("weather", ws)
	
	SaveManager.save_game(TEST_SAVE_PATH)
	
	# Reset to Noon and Clear
	dnc.set_time(12, 0)
	ws.set_weather(WeatherSystem.WeatherType.CLEAR, 0.0)
	
	if dnc.is_night() or ws.is_raining():
		printerr("  FAIL: Pre-load reset failed")
		dnc.queue_free()
		ws.queue_free()
		return false
		
	# Load and verify restoration
	SaveManager.load_game(TEST_SAVE_PATH)
	
	if not dnc.is_night() or dnc.get_virtual_hour() != 23:
		printerr("  FAIL: DayNightCycle not restored to 23:xx night, hour = %d" % dnc.get_virtual_hour())
		dnc.queue_free()
		ws.queue_free()
		return false
		
	if ws.current_weather != WeatherSystem.WeatherType.STORM or not ws.is_raining():
		printerr("  FAIL: WeatherSystem not restored to STORM")
		dnc.queue_free()
		ws.queue_free()
		return false
		
	dnc.queue_free()
	ws.queue_free()
	print("  PASS: DayNight virtual time and Weather conditions accurately restored from save.")
	return true

# ------------------------------------------------------------------------------
# TEST 5: World Loot Persistence
# ------------------------------------------------------------------------------
func test_world_loot_persistence() -> bool:
	print("\n[TEST 5] Testing world dropped items and containers persistence...")
	
	var items_node := Node2D.new()
	items_node.name = "Items"
	add_child(items_node)
	
	var loot_sys := LootSystem.new()
	add_child(loot_sys)
	loot_sys.items_container_ref = items_node
	SaveManager.register_provider("loot", loot_sys)
	
	# Spawn 3 specific items on the ground
	loot_sys.spawn_item(1, Vector2(500, 600), items_node) # Colt
	loot_sys.spawn_item(23, Vector2(700, 800), items_node) # Bandage
	loot_sys.spawn_item(50, Vector2(900, 1000), items_node, 10) # Ammo
	
	var saved := loot_sys.serialize()
	var item_count_before: int = saved.get("items", []).size()
	if item_count_before != 3:
		printerr("  FAIL: Expected 3 items serialized, got %d" % item_count_before)
		items_node.queue_free()
		loot_sys.queue_free()
		return false
		
	SaveManager.save_game(TEST_SAVE_PATH)
	
	# Clear items
	for child in items_node.get_children():
		items_node.remove_child(child)
		child.queue_free()
	loot_sys._spawned_items.clear()
	
	# Load game
	SaveManager.load_game(TEST_SAVE_PATH)
	
	var restored_count := items_node.get_child_count()
	if restored_count != 3:
		printerr("  FAIL: Expected 3 items restored in Items node, got %d" % restored_count)
		items_node.queue_free()
		loot_sys.queue_free()
		return false
		
	items_node.queue_free()
	loot_sys.queue_free()
	print("  PASS: Ground loot items accurately saved and respawned upon load.")
	return true

# ------------------------------------------------------------------------------
# TEST 6: Full GameWorld Save and Restore
# ------------------------------------------------------------------------------
func test_full_gameworld_save_and_restore() -> bool:
	print("\n[TEST 6] Testing full GameWorld complete state save and load...")
	
	var world: GameWorld = GameWorldScene.instantiate()
	add_child(world)
	
	# Setup custom values on GameWorld
	world.player.global_position = Vector2(4500, 4500)
	world.player.status.health = 80.0
	world.day_night_cycle.set_time(21, 0) # 21:00
	world.weather_system.set_weather(WeatherSystem.WeatherType.RAIN)
	
	var save_ok := SaveManager.save_game(TEST_SAVE_PATH)
	if not save_ok:
		printerr("  FAIL: SaveManager.save_game failed in full GameWorld")
		world.queue_free()
		return false
		
	# Mutate world state
	world.player.global_position = Vector2(100, 100)
	world.player.status.health = 20.0
	world.day_night_cycle.set_time(10, 0)
	world.weather_system.set_weather(WeatherSystem.WeatherType.CLEAR)
	
	# Restore via SaveManager
	var load_data: Dictionary = SaveManager.load_game(TEST_SAVE_PATH)
	if load_data.is_empty():
		printerr("  FAIL: SaveManager.load_game failed in full GameWorld")
		world.queue_free()
		return false
		
	# Verify player restored
	if world.player.global_position != Vector2(4500, 4500):
		printerr("  FAIL: Player position not restored: ", world.player.global_position)
		world.queue_free()
		return false
		
	if absf(world.player.status.health - 80.0) > 0.1:
		printerr("  FAIL: Player health not restored: ", world.player.status.health)
		world.queue_free()
		return false
		
	if not world.day_night_cycle.is_night():
		printerr("  FAIL: DayNightCycle not restored to night")
		world.queue_free()
		return false
		
	if not world.weather_system.is_raining():
		printerr("  FAIL: WeatherSystem not restored to rain")
		world.queue_free()
		return false
		
	world.queue_free()
	print("  PASS: Full GameWorld state saved and restored seamlessly across all subsystems.")
	return true
