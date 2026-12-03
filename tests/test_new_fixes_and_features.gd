extends Node

## Automated test suite for new fixes and features:
## 1. Enemy animation directional frames
## 2. Starter clothes, skin protection, and inventory slots count
## 3. Clothes/gear swap logic and contents preservation
## 4. Minimap 16x16 exploration, rendering, and serialization
## 5. In-game Pause Menu and Game State pausing

func _ready() -> void:
	print("========================================")
	print("RUNNING COMPREHENSIVE FIXES & FEATURES TESTS")
	print("========================================")
	
	var all_passed := true
	all_passed = test_enemy_animations() and all_passed
	all_passed = test_starter_clothes_and_slots() and all_passed
	all_passed = test_gear_swap_and_preservation() and all_passed
	all_passed = test_minimap_system() and all_passed
	all_passed = test_pause_menu_system() and all_passed
	
	print("========================================")
	if all_passed:
		print("ALL NEW FIXES & FEATURES TESTS PASSED! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("TESTS FAILED!")
		get_tree().quit(1)

func test_enemy_animations() -> bool:
	print("\n[TEST 1] Testing enemy animation directional frames formula...")
	var zombie_scene := preload("res://scenes/ai/zombie.tscn")
	if not zombie_scene:
		printerr("FAIL: zed.tscn not found")
		return false
		
	var zombie: ZombieAI = zombie_scene.instantiate()
	add_child(zombie)
	
	# Test directions:
	# Down = 0 -> idle: 0, walk: 4..7
	# Up = 1 -> idle: 1, walk: 8..11
	# Right = 2 -> idle: 2, walk: 12..15
	# Left = 3 -> idle: 3, walk: 16..19
	
	var directions = [
		{"dir": Vector2.DOWN, "idx": 0, "idle": 0, "walk_min": 4, "walk_max": 7},
		{"dir": Vector2.UP, "idx": 1, "idle": 1, "walk_min": 8, "walk_max": 11},
		{"dir": Vector2.RIGHT, "idx": 2, "idle": 2, "walk_min": 12, "walk_max": 15},
		{"dir": Vector2.LEFT, "idx": 3, "idle": 3, "walk_min": 16, "walk_max": 19},
	]
	
	for d in directions:
		zombie.facing_direction = d["dir"]
		zombie.velocity = Vector2.ZERO
		zombie._animate(0.1)
		if zombie.sprite.frame != d["idle"]:
			printerr("FAIL: Idle frame for direction %s expected %d, got %d" % [d["dir"], d["idle"], zombie.sprite.frame])
			zombie.queue_free()
			return false
			
		zombie.velocity = d["dir"] * 50.0
		zombie._animate(0.1)
		if zombie.sprite.frame < d["walk_min"] or zombie.sprite.frame > d["walk_max"]:
			printerr("FAIL: Walk frame for direction %s expected between %d..%d, got %d" % [d["dir"], d["walk_min"], d["walk_max"], zombie.sprite.frame])
			zombie.queue_free()
			return false
			
	zombie.queue_free()
	print("PASS: Enemy directional idle and walking frames are 100% correct!")
	return true

func test_starter_clothes_and_slots() -> bool:
	print("\n[TEST 2] Testing starter clothes, skin protection, and slot capacity...")
	var player_scene := preload("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate()
	add_child(player)
	
	var sprites: Node2D = player.get_node("Sprites")
	var skin_sprite: Sprite2D = sprites.get_child(0)
	if not skin_sprite.texture:
		printerr("FAIL: Player skin texture is missing!")
		player.queue_free()
		return false
		
	# Verify clothes and pants equipped
	var inv: PlayerInventory = player.inventory
	var clothes: Item = inv.equipment_slots[PlayerInventory.EquipmentType.CLOTHES]
	var pants: Item = inv.equipment_slots[PlayerInventory.EquipmentType.PANTS]
	
	if not is_instance_valid(clothes):
		printerr("FAIL: Player starter clothes not equipped!")
		player.queue_free()
		return false
		
	if not is_instance_valid(pants):
		printerr("FAIL: Player starter pants not equipped!")
		player.queue_free()
		return false
		
	# Verify pockets slot capacity
	var pockets: Gear = inv.equipment_slots[PlayerInventory.EquipmentType.PLAYER_SLOT]
	if not pockets or pockets.get_resource().slot_number != 1:
		printerr("FAIL: Player slot number expected 1, got %d" % (pockets.get_resource().slot_number if pockets else 0))
		player.queue_free()
		return false
		
	# Verify total available starter slots:
	# Player slot (1) + T-shirt (2) + Jeans (2) = 5 slots
	var total_slots := 0
	for gear in inv.get_gear_sort_by_durability():
		total_slots += gear.get_resource().slot_number
		
	if total_slots < 5:
		printerr("FAIL: Expected at least 5 starter slots, got %d" % total_slots)
		player.queue_free()
		return false
		
	# Verify skin was not cleared by equipment updates
	if not skin_sprite.texture:
		printerr("FAIL: Skin sprite was cleared by equipment changes!")
		player.queue_free()
		return false
		
	player.queue_free()
	print("PASS: Player spawns fully clothed with intact skin sprite and %d loot slots!" % total_slots)
	return true

func test_gear_swap_and_preservation() -> bool:
	print("\n[TEST 3] Testing gear swapping and slotted items preservation...")
	var player_scene := preload("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate()
	add_child(player)
	
	var inv: PlayerInventory = player.inventory
	
	# Put an item into current clothes
	var current_clothes: Gear = inv.equipment_slots[PlayerInventory.EquipmentType.CLOTHES]
	var canned_beans: Item = ItemCreator.create_item_from_id(61) # Baked Beans
	current_clothes.add_to_slot(canned_beans)
	
	# Create a new jacket (Hunter Jacket, id 101)
	var new_jacket: Gear = ItemCreator.create_item_from_id(101)
	var success := inv.put_to_inventory(new_jacket, false)
	if not success:
		printerr("FAIL: Could not equip new jacket!")
		player.queue_free()
		return false
		
	# Verify new jacket is equipped
	if inv.equipment_slots[PlayerInventory.EquipmentType.CLOTHES] != new_jacket:
		printerr("FAIL: New jacket is not in CLOTHES slot!")
		player.queue_free()
		return false
		
	# Verify canned beans was preserved in player's inventory
	var found_beans := false
	for gear in inv.get_gear_sort_by_durability():
		for s in gear.slots:
			if is_instance_valid(s) and s.get_item_id() == 61:
				found_beans = true
				break
				
	if not found_beans:
		printerr("FAIL: Stored item (beans) was lost when swapping jacket!")
		player.queue_free()
		return false
		
	player.queue_free()
	print("PASS: Gear swap successfully transferred stored items to new gear without loot loss!")
	return true

func test_minimap_system() -> bool:
	print("\n[TEST 4] Testing Minimap UI system...")
	var minimap_scene := preload("res://scenes/ui/minimap.tscn")
	if not minimap_scene:
		printerr("FAIL: minimap.tscn not found!")
		return false
		
	var minimap: MinimapUI = minimap_scene.instantiate()
	add_child(minimap)
	
	# Test initial hidden state
	if minimap.visible:
		printerr("FAIL: Minimap should be hidden initially!")
		minimap.queue_free()
		return false
		
	# Test toggle
	minimap.toggle_map()
	if not minimap.visible:
		printerr("FAIL: Minimap did not open on toggle!")
		minimap.queue_free()
		return false
		
	# Test serialization
	minimap.discovered_blocks[5][5] = true
	var saved := minimap.serialize()
	if not saved.has("discovered") or not saved["discovered"][5][5]:
		printerr("FAIL: Minimap serialization failed!")
		minimap.queue_free()
		return false
		
	# Test deserialization
	minimap.discovered_blocks[5][5] = false
	minimap.deserialize(saved)
	if not minimap.discovered_blocks[5][5]:
		printerr("FAIL: Minimap deserialization failed!")
		minimap.queue_free()
		return false
		
	minimap.toggle_map()
	if minimap.visible:
		printerr("FAIL: Minimap did not close on toggle!")
		minimap.queue_free()
		return false
		
	minimap.queue_free()
	print("PASS: Minimap UI toggles, explores, serializes and deserializes correctly!")
	return true

func test_pause_menu_system() -> bool:
	print("\n[TEST 5] Testing in-game Pause Menu...")
	var pause_scene := preload("res://scenes/ui/pause_menu.tscn")
	if not pause_scene:
		printerr("FAIL: pause_menu.tscn not found!")
		return false
		
	var pause_menu: PauseMenu = pause_scene.instantiate()
	add_child(pause_menu)
	
	if pause_menu.visible:
		printerr("FAIL: PauseMenu should be hidden initially!")
		pause_menu.queue_free()
		return false
		
	# Test pausing
	pause_menu.pause_game()
	if not pause_menu.visible or not get_tree().paused:
		printerr("FAIL: PauseMenu failed to pause game!")
		pause_menu.queue_free()
		return false
		
	# Test resume
	pause_menu.resume_game()
	if pause_menu.visible or get_tree().paused:
		printerr("FAIL: PauseMenu failed to resume game!")
		pause_menu.queue_free()
		return false
		
	pause_menu.queue_free()
	print("PASS: Pause Menu pauses/unpauses engine and toggles smoothly!")
	return true
