extends Node

func _ready() -> void:
	print("--- TESTING DEATH AND RESTART FLOW ---")
	
	# Simulate player death
	PlayerStatus.health = 0.0
	PlayerStatus.is_bleeding = true
	PlayerStatus.is_sick = true
	
	print("PlayerStatus after death: health=%f, is_bleeding=%s, is_sick=%s" % [
		PlayerStatus.health, PlayerStatus.is_bleeding, PlayerStatus.is_sick
	])
	
	# Instantiate player without manual reset
	var p_scene := load("res://character/player/player.tscn") as PackedScene
	var p1 = p_scene.instantiate() as Player
	add_child(p1)
	
	print("Player 1 after spawn: is_dead=%s, health=%f, hunger=%f" % [p1.is_dead, p1.status.health, p1.status.hunger])
	assert(not p1.is_dead, "Player must not be dead upon spawn!")
	assert(p1.status.health == p1.status.max_health, "Player health must be reset to max_health upon spawn!")
	assert(not p1.status.is_bleeding, "Player bleeding must be cleared upon spawn!")
	assert(not p1.status.is_sick, "Player sickness must be cleared upon spawn!")
	
	# TEST RELOAD & EQUIP WORKFLOW:
	print("\n--- TESTING RELOAD & EQUIP WORKFLOW ---")
	var kolt_res := load("res://item/res/ranged_weapon/kolt_1911.tres") as RangedWeaponResource
	var ammo_res := load("res://item/res/number_item/.45_acp_ammo.tres") as NumberItemResource
	
	var kolt := Pistol.new()
	kolt.resource = kolt_res
	kolt._ready()
	
	var ammo := NumberItem.new()
	ammo.resource = ammo_res
	ammo.number = 15
	
	# Put Colt and ammo into backpack/inventory
	var pslot: Gear = p1.inventory.equipment_slots[PlayerInventory.EquipmentType.PLAYER_SLOT]
	var clothes: Gear = p1.inventory.equipment_slots[PlayerInventory.EquipmentType.CLOTHES]
	pslot.slots[0] = kolt
	clothes.slots[0] = ammo
	
	# Test equipping firearm from backpack slot
	assert(p1.inventory.equip_item_from_inventory(kolt), "Should equip Colt from inventory!")
	assert(p1.inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL] == kolt, "Colt must be in PISTOL slot!")
	assert(pslot.slots[0] == null, "Vacated slot in backpack must be null!")
	assert(p1.weapon_state == PlayerStateMachine.WeaponState.PISTOL, "Player weapon_state should switch to PISTOL!")
	
	# Test context menu reload options for ammo while Colt has 0 rounds
	var reload_opts_initial = ItemActionTable.create_reload_options(ammo)
	print("Reload options for .45 ACP ammo when Colt empty: %d found" % reload_opts_initial.size())
	assert(reload_opts_initial.size() == 1, "Must have 1 reload option for equipped empty Colt!")
	assert("Kolt 1911" in reload_opts_initial[0].name, "Reload option should mention Kolt 1911!")
	
	# Test reloading Colt with .45 ammo
	print("Colt initial rounds: %d / %d" % [kolt.get_round_count(), kolt_res.mag_size])
	ItemActionTable.weapon_reload.call(kolt, ammo)
	print("Colt after reload: %d rounds, Remaining ammo: %d" % [kolt.get_round_count(), ammo.number])
	assert(kolt.get_round_count() == 7, "Colt 1911 should have 7 rounds!")
	assert(ammo.number == 8, "Ammo should have 8 rounds remaining (15 - 7)!")
	
	# Test eject
	var ejected = kolt.eject()
	assert(kolt.get_round_count() == 0, "Colt should have 0 rounds after eject!")
	assert(ejected.number == 7, "Ejected ammo should have 7 rounds!")
	ejected.queue_free()
	
	# Test unequip
	assert(p1.inventory.unequip_item(kolt), "Should unequip Colt back into backpack!")
	assert(p1.inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL] == null, "PISTOL slot must be null!")
	assert(pslot.slots[0] == kolt, "Colt must be returned to backpack slot!")
	
	# Test reloading an unequipped firearm inside backpack
	var reload_opts_backpack = ItemActionTable.create_reload_options(ammo)
	print("Reload options when Colt is in backpack: %d found" % reload_opts_backpack.size())
	assert(reload_opts_backpack.size() > 0, "Ammo must offer reload option for firearms stored in backpack!")
	assert("Kolt 1911" in reload_opts_backpack[0].name, "Reload option should mention Kolt 1911!")
	
	# Execute reload option on backpack weapon
	reload_opts_backpack[0].action.call()
	assert(kolt.get_round_count() == 7, "Colt in backpack should be loaded with 7 rounds!")
	assert(ammo.number == 1, "Ammo should have 1 round remaining (8 - 7)!")
	
	p1.queue_free()
	print("\nALL DEATH, RESTART, EQUIP & RELOAD CHECKS PASSED SUCCESSFULLY!")
	get_tree().quit(0)
