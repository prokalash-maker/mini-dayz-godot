extends Node

func _ready() -> void:
	print("--- TESTING INVENTORY RELOAD RUNTIME ---")
	
	# Instantiate GameWorld
	var gw_scene := load("res://scenes/world/game_world.tscn") as PackedScene
	var gw = gw_scene.instantiate()
	add_child(gw)
	
	var player = gw.find_child("Player", true, false) as Player
	assert(player != null, "Player found in GameWorld")
	
	var inv_ui = gw.find_child("InventoryUI", true, false)
	assert(inv_ui != null, "InventoryUI found")
	
	# Give player AK-74
	var ak_res := load("res://item/res/ranged_weapon/ak-74.tres") as RangedWeaponResource
	var ak := MainWeapon.new()
	ak.resource = ak_res
	ak._ready()
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] = ak
	player.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
	
	# Give player 5.45x39 ammo
	var ammo_res := load("res://item/res/number_item/5.45x39_ammo.tres") as NumberItemResource
	var ammo := NumberItem.new()
	ammo.resource = ammo_res
	ammo.number = 30
	var pslot: Gear = player.inventory.equipment_slots[0]
	pslot.slots[0] = ammo
	
	player.inventory.update_inventory_ui()
	
	print("Equipped weapon: %s, rounds: %d/%d" % [ak.get_item_name(), ak.get_round_count(), ak_res.mag_size])
	print("Ammo in slot 0: %s (id: %d), count: %d" % [ammo.get_item_name(), ammo.get_item_id(), ammo.number])
	
	# Check options on AMMO
	var ammo_options = ItemActionTable.create_options(ammo)
	print("Options for ammo (%s):" % ammo.get_item_name())
	for opt in ammo_options:
		print("  - [Option] %s" % opt.name)
		
	# Check options on WEAPON
	var weapon_options = ItemActionTable.create_options(ak)
	print("Options for weapon (%s):" % ak.get_item_name())
	for opt in weapon_options:
		print("  - [Option] %s" % opt.name)
		
	# Test clicking the "Load" option
	var loaded := false
	for opt in ammo_options:
		if opt.name.begins_with("Load"):
			print("Executing ammo option: %s" % opt.name)
			opt.action.call()
			loaded = true
			break
			
	print("After clicking ammo option -> AK rounds: %d, ammo count: %s" % [
		ak.get_round_count(),
		ammo.number if is_instance_valid(ammo) else "freed"
	])
	
	# Test player start_reload()
	ak.eject()
	print("AK rounds after eject: %d" % ak.get_round_count())
	var ammo_new := NumberItem.new()
	ammo_new.resource = ammo_res
	ammo_new.number = 30
	pslot.slots[0] = ammo_new
	player.inventory.update_inventory_ui()
	
	print("Calling player.start_reload()...")
	var r_started = player.start_reload()
	print("start_reload() returned: %s, is_reloading: %s, duration: %f" % [r_started, player.is_reloading, player.reload_duration])
	
	# Advance time to complete reload
	player.reload_timer = 0.05
	player._physics_process(0.1)
	print("After reload timer expired -> is_reloading: %s, AK rounds: %d" % [player.is_reloading, ak.get_round_count()])
	
	gw.queue_free()
	get_tree().quit(0)
