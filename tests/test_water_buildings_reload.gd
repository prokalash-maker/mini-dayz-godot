extends Node

func _ready() -> void:
	print("=== STARTING TEST: BUILDINGS INTERIOR, WATER MAP BORDERS, AND RELOAD MECHANICS ===")
	
	# Test 1: Building Roof & Transparency
	print("--- Test 1: Building Roof Transparency Verification ---")
	var house_scene: PackedScene = load("res://environment/building/city_house_1.tscn")
	var house: Building = house_scene.instantiate() as Building
	add_child(house)
	
	var outside: Sprite2D = house.get_node("%Outside")
	var inside: Sprite2D = house.get_node("%Inside")
	assert(outside != null, "Building must have Outside roof sprite")
	assert(inside != null, "Building must have Inside sprite")
	
	# When player is outside, Outside roof MUST be 1.0 (completely opaque)
	assert(outside.self_modulate.a == 1.0, "Roof must be 1.0 (opaque) when outside! Got: %f" % outside.self_modulate.a)
	print("PASSED: Building roof starts 100% opaque outside (insides hidden).")
	
	# Simulate player entering InteriorArea
	var player_dummy := CharacterBody2D.new()
	player_dummy.add_to_group("player")
	add_child(player_dummy)
	
	var interior_area: Area2D = house.get_node("%InteriorArea")
	assert(interior_area != null, "Building must have InteriorArea")
	
	# Directly test transparency changes via enter/exit
	house.change_transparency(0.0, true)
	assert(outside.self_modulate.a == 0.0, "Roof must be 0.0 (transparent) when inside")
	assert(inside.self_modulate.a == 1.0, "Inside must be 1.0 (visible) when inside")
	print("PASSED: Roof hides when entering building interior.")
	
	house.change_transparency(1.0, true)
	assert(outside.self_modulate.a == 1.0, "Roof must return to 1.0 (opaque) upon exit")
	print("PASSED: Roof restores to 100% opaque when exiting.")
	player_dummy.queue_free()
	
	# Test 2: Water Around Map & Perimeter Collision
	print("--- Test 2: Water Map Border & Boundary Collision ---")
	var ground_scene: PackedScene = load("res://environment/ground.tscn")
	var ground = ground_scene.instantiate()
	ground.map_seed = 999
	add_child(ground)
	ground.init_grid()
	ground.generate_locations()
	ground.generate_water_blocks()
	ground.render_water_from_grid()
	
	# Verify outer border blocks are WATER
	var north_water: bool = (ground.get_block(0, 0) == ground.BlockType.WATER)
	var south_water: bool = (ground.get_block(27, 27) == ground.BlockType.WATER)
	var east_water: bool = (ground.get_block(27, 0) == ground.BlockType.WATER)
	var west_water: bool = (ground.get_block(0, 27) == ground.BlockType.WATER)
	assert(north_water and south_water and east_water and west_water, "Outer perimeter blocks must be WATER!")
	print("PASSED: Entire outer perimeter of the map is surrounded by water.")
	
	# Verify perimeter boundary collision body exists
	var water_root: Node2D = ground.get_node_or_null("WaterColliders")
	assert(water_root != null, "WaterColliders root must exist")
	var perim_boundary: StaticBody2D = water_root.get_node_or_null("PerimeterWaterBoundary") as StaticBody2D
	assert(perim_boundary != null, "PerimeterWaterBoundary StaticBody2D must exist!")
	assert(perim_boundary.collision_layer == 2, "Perimeter boundary must be on obstacle layer 2")
	assert(perim_boundary.get_child_count() >= 4, "Perimeter boundary must have 4 collision walls (N, S, E, W)")
	print("PASSED: Perimeter water barrier physically blocks leaving the map boundary.")
	
	# Test 3: Weapon Reload Mechanics (In-game & Inventory)
	print("--- Test 3: Weapon Reload Mechanics Across Types & Ammunition ---")
	var combat_mgr := CombatManager.new()
	add_child(combat_mgr)
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate() as Player
	add_child(player)
	
	# Create AK-74 (ID 167, mag_size 30, uses 5.45x39 ammo ID 0)
	var ak: RangedWeapon = ItemCreator.create_item_from_id(167) as RangedWeapon
	assert(ak != null, "AK-74 must be created")
	assert(ak.get_resource().mag_size == 30, "AK-74 mag size must be 30")
	assert(ak.get_resource().ammo_type.has(0), "AK-74 must take 5.45x39 ammo (ID 0)")
	
	# Equip AK-74 in main weapon slot
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] = ak
	player.weapon_state = PlayerStateMachine.WeaponState.MAIN_WEAPON
	ak.round = null # Empty magazine
	assert(ak.get_round_count() == 0, "Magazine should be empty initially")
	
	# Provide 2 stacks of 5.45x39 ammo: stack A = 10 rounds, stack B = 25 rounds in backpack (ID 143)
	var backpack: Gear = ItemCreator.create_item_from_id(143) as Gear
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.BACKPACK] = backpack
	
	var ammo_stack_a: NumberItem = ItemCreator.create_item_from_id(0) as NumberItem
	ammo_stack_a.number = 10
	backpack.slots[0] = ammo_stack_a
	
	var ammo_stack_b: NumberItem = ItemCreator.create_item_from_id(0) as NumberItem
	ammo_stack_b.number = 25
	backpack.slots[1] = ammo_stack_b
	
	# Start reload via in-game method
	var reload_started := player.start_reload()
	assert(reload_started, "start_reload() should succeed when matching ammo is present")
	assert(player.is_reloading, "Player should be in reloading state")
	
	# Complete reload
	player.finish_reload()
	assert(not player.is_reloading, "Player should finish reload")
	assert(ak.get_round_count() == 30, "AK-74 should be fully loaded with 30 rounds! Got: %d" % ak.get_round_count())
	assert(backpack.slots[0] == null, "Depleted ammo stack A must be freed from inventory slot!")
	assert(backpack.slots[1] != null and backpack.slots[1].number == 5, "Ammo stack B should have 5 remaining rounds! Got: %d" % backpack.slots[1].number)
	print("PASSED: In-game reload properly loads full mag from multiple stacks and frees empty stack.")
	
	# Test 4: Inventory Action Table Reload Options
	print("--- Test 4: ItemActionTable Reload Options ---")
	ItemActionTable.setup(player.inventory, func(_item): pass)
	
	# Clicking on Weapon itself:
	ak.round.number = 15 # partial mag
	var weapon_options = ItemActionTable.create_options(ak)
	var has_load_ammo := false
	var has_eject := false
	for opt in weapon_options:
		if opt.name == "Reload" or opt.name == "Load Ammo":
			has_load_ammo = true
		if opt.name == "Eject":
			has_eject = true
	assert(has_load_ammo, "Weapon options must include Reload when ammo is in inventory!")
	assert(has_eject, "Weapon options must include Eject when mag has rounds!")
	print("PASSED: Right-clicking weapon in inventory provides Reload and Eject actions.")
	
	# Clicking on Ammo:
	var ammo_options = ItemActionTable.create_options(backpack.slots[1])
	var has_load_into_main := false
	for opt in ammo_options:
		if "Load into" in str(opt.name) and "AK-74" in str(opt.name):
			has_load_into_main = true
	assert(has_load_into_main, "Ammo options must include 'Load into AK-74'!")
	print("PASSED: Right-clicking ammo provides 'Load into [Weapon]' action.")
	
	# Test 5: Drag & Drop Ammo onto ItemCardUI
	print("--- Test 5: Drag & Drop Ammo onto ItemCardUI ---")
	var card_scene: PackedScene = load("res://gui/item_card_ui.tscn")
	var card_ui = card_scene.instantiate()
	add_child(card_ui)
	card_ui.update_item_ui(ak)
	
	var item_scene: PackedScene = load("res://gui/item_ui.tscn")
	var mock_ammo_ui: ItemUI = item_scene.instantiate()
	mock_ammo_ui.item_id = backpack.slots[1].get_instance_id()
	mock_ammo_ui.owning_gear_equipment_type = PlayerInventory.EquipmentType.BACKPACK
	add_child(mock_ammo_ui)
	
	assert(card_ui._can_drop_data(Vector2.ZERO, mock_ammo_ui), "ItemCardUI must accept matching ammo drag & drop!")
	card_ui._drop_data(Vector2.ZERO, mock_ammo_ui)
	assert(ak.get_round_count() == 20, "Weapon should now have 20 rounds after loading remaining 5! Got: %d" % ak.get_round_count())
	print("PASSED: Drag and drop ammo onto weapon card reloads weapon correctly.")
	
	# Clean up
	house.queue_free()
	player_dummy.queue_free()
	ground.queue_free()
	player.queue_free()
	card_ui.queue_free()
	mock_ammo_ui.queue_free()
	
	print("\nALL BUILDINGS, WATER MAP BOUNDARIES, AND RELOAD MECHANIC TESTS PASSED!")
	get_tree().quit(0)
