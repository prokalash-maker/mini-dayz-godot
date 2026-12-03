extends Node

func _ready() -> void:
	print("--- VERIFYING COMPLETE PICKUP & SLOT BEHAVIOR ---")
	var player_scene = load("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate() as Player
	add_child(player)
	
	var inv: PlayerInventory = player.inventory
	
	# TEST 1: Stacking 5 ammo (stack limit 30)
	print("\n[TEST 1] Picking up 5 ammo into stackable slot...")
	var ammo_list: Array[Item] = []
	for i in range(5):
		var ammo: Item = ItemCreator.create_item_from_id(4) # 9mm ammo
		(ammo as NumberItem).number = 5
		add_child(ammo)
		ammo_list.append(ammo)
		var ok: bool = inv.put_to_inventory(ammo, true)
		assert(ok, "Ammo pickup should succeed!")
		
	# First ammo became the slot item; remaining 4 ammo must be freed/removed from world!
	var ammo_in_world := 0
	for a in ammo_list:
		if is_instance_valid(a) and is_instance_valid(a.get_parent()):
			ammo_in_world += 1
	print("Ammo remaining in world: ", ammo_in_world, " (must be 0)")
	assert(ammo_in_world == 0, "All fully stacked ammo must be freed and removed from world!")
	
	# Find stacked ammo in inventory and verify number is 25
	var stacked_number := 0
	for eq in inv.equipment_slots:
		if eq and eq is Gear:
			for s in (eq as Gear).slots:
				if is_instance_valid(s) and s.get_item_id() == 4:
					stacked_number = (s as NumberItem).number
	print("Total stacked ammo count: ", stacked_number, " (expected: 25)")
	assert(stacked_number == 25, "Ammo should stack to 25!")
	print("PASS: Stacking correctly frees world nodes and pools counts without ghost items.")
	
	# TEST 2: Fill remaining 4 slots with craft items
	print("\n[TEST 2] Filling inventory to exact maximum capacity (5 total slots)...")
	var craft_items: Array[Item] = []
	for i in range(4):
		var craft_item: Item = ItemCreator.create_item_from_id(86)
		add_child(craft_item)
		craft_items.append(craft_item)
		var ok: bool = inv.put_to_inventory(craft_item, true)
		assert(ok, "Filling remaining slots should succeed!")
		
	# Now inventory has 1 ammo slot + 4 craft slots = 5 slots filled.
	# Try to pick up 7th craft item
	print("\n[TEST 3] Trying to pick up item when inventory is 100% full...")
	var overflow_item: Item = ItemCreator.create_item_from_id(86)
	add_child(overflow_item)
	var overflow_ok: bool = inv.put_to_inventory(overflow_item, true)
	print("Overflow item pickup success: ", overflow_ok, " (expected: false)")
	assert(not overflow_ok, "Overflow item must NOT be picked up!")
	assert(is_instance_valid(overflow_item.get_parent()), "Overflow item must remain in world, NOT disappear!")
	print("PASS: Overflow item preserved in world without disappearing.")
	
	print("\n========================================")
	print("ALL PICKUP & SLOT TESTS PASSED! (Code 0)")
	print("========================================")
	get_tree().quit(0)
