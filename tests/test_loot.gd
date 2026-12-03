extends Node

## Automated test suite for Phase 4: Loot System & Inventory
## Verifies weighted loot tables, ItemCreator, world item spawning,
## container loot population, player inventory stacking/slotting/dropping,
## and full inventory save/load serialization.

const GameWorldScene := preload("res://scenes/world/game_world.tscn")
const PlayerScene := preload("res://character/player/player.tscn")

func _ready() -> void:
	print("========================================")
	print("RUNNING PHASE 4 LOOT & INVENTORY TESTS")
	print("========================================")
	
	var all_passed := true
	all_passed = test_loot_tables() and all_passed
	all_passed = test_item_spawning() and all_passed
	all_passed = test_inventory_operations() and all_passed
	all_passed = test_inventory_serialization() and all_passed
	all_passed = test_world_loot_integration() and all_passed
	
	print("========================================")
	if all_passed:
		print("PHASE 4 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 4 TESTS FAILED!")
		get_tree().quit(1)

func test_loot_tables() -> bool:
	print("\n[TEST 1] Testing weighted loot tables across all categories...")
	var categories: Array = [
		LootTables.LootCategory.RESIDENTIAL,
		LootTables.LootCategory.MEDICAL,
		LootTables.LootCategory.MILITARY,
		LootTables.LootCategory.INDUSTRIAL,
		LootTables.LootCategory.HUNTING,
		LootTables.LootCategory.POLICE,
		LootTables.LootCategory.CAR_TRUNK,
		LootTables.LootCategory.SURVIVOR,
		LootTables.LootCategory.RANDOM_WORLD
	]
	
	var rng = RandomNumberGenerator.new()
	rng.seed = 777
	
	for cat in categories:
		for i in range(10):
			var result = LootTables.roll_item(cat, rng)
			if result.is_empty():
				printerr("  FAIL: Loot table returned empty dict for category %d" % cat)
				return false
			var item_id: int = result.get("id", -1)
			if item_id < 0:
				printerr("  FAIL: Invalid item_id rolled for category %d" % cat)
				return false
			var item: Item = ItemCreator.create_item_from_id(item_id)
			if not is_instance_valid(item):
				printerr("  FAIL: Could not create item from rolled ID %d" % item_id)
				return false
			item.free()
			
	print("  PASS: All 9 loot categories verified and successfully instantiate valid items.")
	return true

func test_item_spawning() -> bool:
	print("\n[TEST 2] Testing LootSystem world item and container spawning...")
	var loot_sys = LootSystem.new()
	add_child(loot_sys)
	
	var test_parent = Node2D.new()
	add_child(test_parent)
	
	# Spawn a single item (Bandage = 23)
	var item: Item = loot_sys.spawn_item(23, Vector2(100, 200), test_parent, 3)
	if not is_instance_valid(item):
		printerr("  FAIL: Failed to spawn item in world")
		loot_sys.queue_free()
		test_parent.queue_free()
		return false
		
	if item.global_position != Vector2(100, 200):
		printerr("  FAIL: Spawned item position mismatch: %s" % str(item.global_position))
		loot_sys.queue_free()
		test_parent.queue_free()
		return false
		
	if not (item is NumberItem) or item.number != 3:
		printerr("  FAIL: NumberItem stack count not applied properly")
		loot_sys.queue_free()
		test_parent.queue_free()
		return false
		
	# Test container population
	var mock_container = Node2D.new()
	test_parent.add_child(mock_container)
	var spawned: Array[Item] = loot_sys.populate_container(mock_container, LootTables.LootCategory.CAR_TRUNK, test_parent)
	if spawned.is_empty():
		printerr("  FAIL: No items spawned for container")
		loot_sys.queue_free()
		test_parent.queue_free()
		return false
		
	print("  PASS: World item spawning and container population verified.")
	loot_sys.queue_free()
	test_parent.queue_free()
	return true

func test_inventory_operations() -> bool:
	print("\n[TEST 3] Testing inventory equipping, slotting, and dropping...")
	var player = PlayerScene.instantiate() as Player
	add_child(player)
	
	var inv: PlayerInventory = player.inventory
	
	# Equip a backpack (Hunter Backpack = 145)
	var backpack: Item = ItemCreator.create_item_from_id(145)
	var equip_ok := inv.put_to_inventory(backpack, false)
	if not equip_ok or inv.equipment_slots[PlayerInventory.EquipmentType.BACKPACK] == null:
		printerr("  FAIL: Failed to equip backpack to slot")
		player.queue_free()
		return false
		
	# Put ammo into inventory (9mm ammo = 4)
	var ammo: Item = ItemCreator.create_item_from_id(4)
	var put_ok := inv.put_to_inventory(ammo, false)
	if not put_ok:
		printerr("  FAIL: Failed to put ammo into equipped gear slot")
		player.queue_free()
		return false
		
	# Test stack behavior: add more 9mm ammo
	var ammo2: Item = ItemCreator.create_item_from_id(4)
	if ammo2 is NumberItem:
		ammo2.number = 5
	var stack_ok := inv.put_to_inventory(ammo2, false)
	if not stack_ok:
		printerr("  FAIL: Failed to stack compatible ammo into existing slot")
		player.queue_free()
		return false
		
	# Test dropping item into world
	var initial_item_count := get_tree().root.get_child_count()
	inv.drop_item(PlayerInventory.EquipmentType.BACKPACK)
	if inv.equipment_slots[PlayerInventory.EquipmentType.BACKPACK] != null:
		printerr("  FAIL: Backpack still in equipment slot after drop")
		player.queue_free()
		return false
		
	print("  PASS: Equipping gear, slotting, stacking, and dropping verified.")
	player.queue_free()
	return true

func test_inventory_serialization() -> bool:
	print("\n[TEST 4] Testing inventory save & load serialization...")
	var player1 = PlayerScene.instantiate() as Player
	add_child(player1)
	
	# Equip a vest (Bulletproof Vest = 138)
	var vest: Item = ItemCreator.create_item_from_id(138)
	player1.inventory.put_to_inventory(vest, false)
	
	# Add bandage (id = 23)
	var bandage: Item = ItemCreator.create_item_from_id(23)
	if bandage is NumberItem:
		bandage.number = 4
	player1.inventory.put_to_inventory(bandage, false)
	
	var saved_data: Dictionary = player1.serialize()
	if not saved_data.has("inventory") or saved_data["inventory"].is_empty():
		printerr("  FAIL: Inventory serialization empty or missing")
		player1.queue_free()
		return false
		
	# Instantiate player2 and deserialize
	var player2 = PlayerScene.instantiate() as Player
	add_child(player2)
	player2.deserialize(saved_data)
	
	var reloaded_vest = player2.inventory.equipment_slots[PlayerInventory.EquipmentType.VEST]
	if not is_instance_valid(reloaded_vest) or reloaded_vest.get_item_id() != 138:
		printerr("  FAIL: Reloaded player does not have equipped vest (id 138)")
		player1.queue_free()
		player2.queue_free()
		return false
		
	print("  PASS: Player inventory serialization roundtrip verified.")
	player1.queue_free()
	player2.queue_free()
	return true

func test_world_loot_integration() -> bool:
	print("\n[TEST 5] Testing GameWorld loot population & UI setup...")
	var game_world: GameWorld = GameWorldScene.instantiate() as GameWorld
	add_child(game_world)
	
	var items_node: Node2D = game_world.get_node_or_null("Entities/Items")
	if not is_instance_valid(items_node):
		printerr("  FAIL: Entities/Items container missing in GameWorld")
		game_world.queue_free()
		return false
		
	var world_item_count := items_node.get_child_count()
	print("  INFO: GameWorld generated with %d world items." % world_item_count)
	if world_item_count == 0:
		printerr("  FAIL: No items were seeded into the game world")
		game_world.queue_free()
		return false
		
	var inv_ui: Control = game_world.get_node_or_null("CanvasLayer/InventoryUI")
	if not is_instance_valid(inv_ui):
		printerr("  FAIL: InventoryUI node missing in GameWorld")
		game_world.queue_free()
		return false
		
	game_world.queue_free()
	print("  PASS: GameWorld loot population and InventoryUI setup verified.")
	return true
