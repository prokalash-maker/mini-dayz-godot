extends Node

func _ready() -> void:
	print("========================================")
	print("STARTING TEST: ALL FIXES VERIFICATION")
	print("========================================")
	
	var all_passed := true
	
	# TEST 1: Player Collision and Motion Mode
	print("\n--- TEST 1: Player Collision & Motion Mode ---")
	var player_scene := load("res://character/player/player.tscn") as PackedScene
	assert(player_scene != null, "player.tscn should load")
	var player = player_scene.instantiate()
	var col_shape = player.get_node("CollisionShape2D") as CollisionShape2D
	
	if player.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING:
		print("  [PASS] Player motion_mode is MOTION_MODE_FLOATING (1)")
	else:
		print("  [FAIL] Player motion_mode is NOT FLOATING: %d" % player.motion_mode)
		all_passed = false
		
	if col_shape.shape is CircleShape2D:
		var circle := col_shape.shape as CircleShape2D
		print("  [PASS] Player collision shape is CircleShape2D with radius: %f" % circle.radius)
		if circle.radius > 6.0:
			print("  [FAIL] Radius is too large (> 6.0)")
			all_passed = false
	else:
		print("  [FAIL] Player collision shape is NOT CircleShape2D: %s" % col_shape.shape)
		all_passed = false
		
	# TEST 2: Door opening disables collision
	print("\n--- TEST 2: Door Open/Close Mechanics ---")
	var door_scene := load("res://environment/building/door.tscn") as PackedScene
	var door = door_scene.instantiate() as Door
	add_child(door)
	var static_body := door.get_node("%StaticBody2D") as StaticBody2D
	var door1_col := door.get_node("%Door1") as CollisionShape2D
	
	print("  Initial door collision layer: %d, Door1 disabled: %s" % [static_body.collision_layer, door1_col.disabled])
	# Simulate interaction
	door.get_node("InteractionArea").interaction_inputted.emit()
	print("  After open -> is_opened: %s, layer: %d, Door1 disabled: %s" % [door.is_opened, static_body.collision_layer, door1_col.disabled])
	if door.is_opened and static_body.collision_layer == 0:
		print("  [PASS] Door collision layer set to 0 when open!")
	else:
		print("  [FAIL] Door collision layer not 0 when open!")
		all_passed = false
	door.queue_free()

	# TEST 3: Building Y-Sort and Roof Outside ordering
	print("\n--- TEST 3: Building Roof & Facade Sorting ---")
	var houses := ["city_house_1.tscn", "city_house_2.tscn", "city_house_4.tscn"]
	for h in houses:
		var b_scene := load("res://environment/building/" + h) as PackedScene
		var b := b_scene.instantiate() as Building
		var ins: Sprite2D = b.get_node("%Inside")
		var outs: Sprite2D = b.get_node("%Outside")
		if outs.position.y >= ins.position.y:
			print("  [PASS] %s: Outside.y (%.1f) >= Inside.y (%.1f), offset: %s" % [h, outs.position.y, ins.position.y, outs.offset])
		else:
			print("  [FAIL] %s: Outside.y (%.1f) < Inside.y (%.1f)" % [h, outs.position.y, ins.position.y])
			all_passed = false
		if outs.z_index < ins.z_index:
			print("  [FAIL] %s: Outside z_index (%d) < Inside z_index (%d)" % [h, outs.z_index, ins.z_index])
			all_passed = false
		else:
			print("  [PASS] %s: Outside z_index (%d) >= Inside z_index (%d)" % [h, outs.z_index, ins.z_index])
		b.queue_free()

	# TEST 4: Weapon Reloading and Ammo Stacks
	print("\n--- TEST 4: Weapon Reloading and Ammo Loading ---")
	var combat_mgr := CombatManager.new()
	add_child(combat_mgr)
	add_child(player)
	
	# Give player AK-74 and two stacks of 5.45x39 ammo
	var ak_res := load("res://item/res/ranged_weapon/ak-74.tres") as RangedWeaponResource
	var ammo_res := load("res://item/res/number_item/5.45x39_ammo.tres") as NumberItemResource
	
	print("  AK-74 mag_size: %d, ammo_type: %s" % [ak_res.mag_size, ak_res.ammo_type])
	print("  5.45x39 Ammo id: %d, stack_limit: %d" % [ammo_res.id, ammo_res.stack_limit])
	
	if ammo_res.id != 0:
		print("  [FAIL] 5.45x39 ammo id is not 0!")
		all_passed = false
	else:
		print("  [PASS] 5.45x39 ammo id is 0!")
		
	var ak := MainWeapon.new()
	ak.resource = ak_res
	ak._ready()
	
	# Equip AK
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] = ak
	player.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
	
	# Add ammo stack of 20 and stack of 40 into player slot
	var pslot: Gear = player.inventory.equipment_slots[0]
	if pslot.slots.size() < 2:
		pslot.slots.resize(2)
	var ammo1 := NumberItem.new()
	ammo1.resource = ammo_res
	ammo1.number = 20
	pslot.slots[0] = ammo1
	
	var ammo2 := NumberItem.new()
	ammo2.resource = ammo_res
	ammo2.number = 40
	pslot.slots[1] = ammo2
	
	print("  Initial: AK bullets = %d, Ammo Stack 1 = %d, Ammo Stack 2 = %d" % [ak.get_round_count(), ammo1.number, ammo2.number])
	
	# Trigger reload via combat manager
	var reloaded = combat_mgr.reload_equipped_weapon(player.inventory, PlayerInventory.EquipmentType.MAIN_WEAPON)
	print("  Reload result: %s" % reloaded)
	print("  After reload: AK bullets = %d (expected 30), Ammo Stack 1 in slot 0 = %s, Ammo Stack 2 number = %s" % [
		ak.get_round_count(),
		pslot.slots[0],
		ammo2.number if is_instance_valid(ammo2) else "freed"
	])
	
	if ak.get_round_count() == 30:
		print("  [PASS] AK-74 successfully loaded to full capacity (30 rounds) across multiple stacks!")
	else:
		print("  [FAIL] AK-74 rounds != 30 (got %d)" % ak.get_round_count())
		all_passed = false
		
	if pslot.slots[0] == null:
		print("  [PASS] Depleted ammo stack was freed and slot cleared!")
	else:
		print("  [FAIL] Depleted ammo stack was not cleared!")
		all_passed = false
		
	if ammo2.number == 30:
		print("  [PASS] Second ammo stack reduced from 40 to 30!")
	else:
		print("  [FAIL] Second ammo stack number != 30 (got %d)" % ammo2.number)
		all_passed = false

	# TEST 5: Eject / Unload
	print("\n--- TEST 5: Eject Weapon Ammo ---")
	var ejected: NumberItem = ak.eject()
	print("  After eject: AK bullets = %d, Ejected ammo count = %d" % [ak.get_round_count(), ejected.number])
	if ak.get_round_count() == 0 and ejected.number == 30:
		print("  [PASS] Weapon successfully unloaded!")
	else:
		print("  [FAIL] Weapon eject failed!")
		all_passed = false
	ejected.queue_free()

	print("\n========================================")
	if all_passed:
		print("ALL FIXES VERIFIED SUCCESSFULLY! CODE 0")
	else:
		print("SOME CHECKS FAILED!")
	print("========================================")
	
	get_tree().quit(0 if all_passed else 1)
