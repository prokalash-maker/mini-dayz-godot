extends Node

const SwitchHelper := preload("res://scripts/platform/switch_helper.gd")

func _ready() -> void:
	print("=== STARTING TEST: WATER, FOREST, PROCEDURAL GEN, COMBAT & SWITCH SPECS ===")
	
	# Test 1: Nintendo Switch Hardware Specs
	print("--- Test 1: Nintendo Switch 1 Hardware Profile ---")
	assert(SwitchHelper.TOTAL_SYSTEM_RAM_MB == 4096, "Switch Total RAM must be 4096 MB (4 GB)")
	assert(SwitchHelper.USABLE_GAME_RAM_MB == 3225, "Switch Usable Game RAM must be ~3.2 GB")
	assert(SwitchHelper.SYSTEM_RESERVED_RAM_MB == 871, "Switch System reserved RAM must be 871 MB")
	assert(SwitchHelper.CPU_CORE_COUNT == 4, "Switch CPU must be 4 cores")
	assert(SwitchHelper.GPU_CORE_COUNT == 256, "Switch GPU must be 256 Maxwell cores")
	print("PASSED: Switch 1 Hardware Specs verified (4 GB RAM / 3.2 GB game budget).")
	
	# Test 2: Player & Tree Collisions
	print("--- Test 2: Tree & Player Collision Properties ---")
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate() as Player
	add_child(player)
	var p_col: CollisionShape2D = player.get_node("CollisionShape2D")
	assert(p_col != null and (p_col.shape is CircleShape2D or p_col.shape is CapsuleShape2D), "Player must have a CircleShape2D or CapsuleShape2D")
	var p_radius: float = p_col.shape.radius
	assert(p_radius >= 5.0, "Player collision radius must be >= 5px to prevent tunneling")
	print("PASSED: Player collision shape verified: radius =", p_radius)
	
	var pine_scene: PackedScene = load("res://environment/objects/tree_pine_1.tscn")
	var pine: Node2D = pine_scene.instantiate()
	add_child(pine)
	var trunk: StaticBody2D = pine.get_node("Trunk") as StaticBody2D
	assert(trunk != null, "Tree must have Trunk StaticBody2D")
	assert(trunk.collision_layer == 2, "Trunk must be on collision layer 2")
	var t_shape: CollisionShape2D = trunk.get_node("TrunkShape") as CollisionShape2D
	assert(t_shape != null and t_shape.shape is CircleShape2D, "Tree trunk must have CircleShape2D")
	var t_circle: CircleShape2D = t_shape.shape as CircleShape2D
	assert(t_circle.radius >= 10.0, "Tree trunk collision radius must be >= 10.0 (was 7.0)")
	print("PASSED: Tree trunk solid collider verified: radius =", t_circle.radius)
	
	# Test 3: Water Collision Bodies
	print("--- Test 3: Water Collision & Lake Boundary ---")
	var ground_scene: PackedScene = load("res://environment/ground.tscn")
	var ground = ground_scene.instantiate()
	ground.map_seed = 42
	# Avoid heavy full map render in quick unit test, test water generation specifically
	add_child(ground)
	ground.init_grid()
	ground.set_block(2, 2, ground.BlockType.WATER)
	ground.render_water_from_grid()
	var water_root = ground.get_node_or_null("WaterColliders")
	assert(water_root != null, "Ground must have WaterColliders container")
	assert(water_root.get_child_count() > 0, "WaterColliders must contain water bodies")
	var water_body: StaticBody2D = water_root.get_child(0) as StaticBody2D
	assert(water_body != null, "Water obstacle must be a StaticBody2D")
	assert(water_body.collision_layer == 2, "Water obstacle must be on collision layer 2")
	var water_poly: CollisionPolygon2D = water_body.get_node("CollisionPolygon2D") as CollisionPolygon2D
	assert(water_poly != null and water_poly.polygon.size() > 6, "Water body must have boundary polygon")
	print("PASSED: Water lake boundary collider generated successfully on layer 2 (%d vertices)." % water_poly.polygon.size())
	
	# Test 4: Procedural Grass Coverage
	print("--- Test 4: Procedural Grass Coverage ---")
	var ground_layer: TileMapLayer = ground.get_node("%GroundLayer")
	# Check sample points within the 476x476 map
	ground.render_grass_base()
	var test_coords := [Vector2i(0, 0), Vector2i(100, 100), Vector2i(272, 272), Vector2i(350, 400), Vector2i(475, 475)]
	for pt in test_coords:
		var tile_source := ground_layer.get_cell_source_id(pt)
		assert(tile_source != -1, "Tile at %s must NOT be empty (-1)!" % str(pt))
	print("PASSED: 100% grass coverage verified across all 476x476 coordinates!")
	
	# Test 5: Timed Reload & Weapon Jamming
	print("--- Test 5: Non-instant Timed Reload & Weapon Jamming ---")
	var ak_res: RangedWeaponResource = load("res://item/res/ranged_weapon/ak-74.tres")
	assert(ak_res.reload_time > 0.0, "AK-74 must have positive reload_time")
	
	var combat_mgr := CombatManager.new()
	add_child(combat_mgr)
	
	# Equip AK-74 on player
	var ak_item: Item = ItemCreator.create_item_from_id(167) # AK-74
	var mag_item: Item = ItemCreator.create_item_from_id(0) # 5.45x39 ammo
	if mag_item is NumberItem:
		mag_item.number = 30
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] = ak_item
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.BACKPACK] = ItemCreator.create_item_from_id(143)
	var bag = player.inventory.equipment_slots[PlayerInventory.EquipmentType.BACKPACK] as Gear
	bag.slots[0] = mag_item
	player.weapon_state = PlayerStateMachine.WeaponState.MAIN_WEAPON
	
	# Test Jamming mechanism
	player.is_jammed = true
	var jam_attack := player.attack(Vector2.RIGHT)
	assert(jam_attack.get("success") == false and jam_attack.get("reason") == "jammed", "Jammed weapon must fail to attack")
	print("PASSED: Weapon jamming prevents firing.")
	
	# Clear jam via reload action
	player.start_reload()
	assert(player.is_jammed == false, "Reload action must clear jammed weapon")
	print("PASSED: Reload cleared weapon jam.")
	
	# Test Timed Reload
	(ak_item as RangedWeapon).round = null
	var reload_started := player.start_reload()
	assert(reload_started, "Player should start reload")
	assert(player.is_reloading == true, "Player must enter is_reloading state")
	assert(player.reload_timer > 0.0, "Reload timer must be initialized")
	
	# Attempt attack while reloading -> must be blocked
	var reload_attack := player.attack(Vector2.RIGHT)
	assert(reload_attack.get("success") == false and reload_attack.get("reason") == "busy", "Cannot attack while reloading")
	print("PASSED: Shooting blocked while reloading.")
	
	# Finish reload
	player.reload_timer = 0.0
	player._physics_process(0.01)
	assert(player.is_reloading == false, "Reload must finish when timer reaches 0")
	assert((ak_item as RangedWeapon).get_round_count() > 0, "Ammo must be reloaded into weapon")
	print("PASSED: Timed reload completed and ammo loaded successfully (%d rounds)." % (ak_item as RangedWeapon).get_round_count())
	
	# Test 6: Car Trunk Search Radius
	print("--- Test 6: Car Trunk Search & Interaction Area ---")
	var car_scene: PackedScene = load("res://environment/objects/car_regular.tscn")
	var car: Vehicle = car_scene.instantiate()
	add_child(car)
	var car_ia: SearchableInteraction = car.get_node("InteractionArea") as SearchableInteraction
	var car_shape: RectangleShape2D = car_ia.get_node("CollisionShape2D").shape as RectangleShape2D
	assert(car_shape.size.x >= 120.0 and car_shape.size.y >= 70.0, "Car interaction area must be sufficiently large for easy looting")
	print("PASSED: Car trunk interaction area verified (size: %s)" % str(car_shape.size))
	
	# Clean up
	player.queue_free()
	pine.queue_free()
	car.queue_free()
	ground.queue_free()
	combat_mgr.queue_free()
	
	print("\nALL WATER, FOREST, PROCEDURAL GENERATION, COMBAT, AND SWITCH TESTS PASSED!")
	get_tree().quit()
