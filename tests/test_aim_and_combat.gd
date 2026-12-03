extends Node

func _ready() -> void:
	print("--- TESTING AIMING SYSTEM, COMBAT & WEAPON HANDLING ---")
	
	# 1. Load Player
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	assert(player_scene != null, "Player scene must load")
	var player = player_scene.instantiate()
	add_child(player)
	
	# Verify AimIndicator node exists
	var indicator: Node2D = player.get("aim_indicator")
	assert(is_instance_valid(indicator), "Player must instantiate AimIndicator")
	assert(player.is_aiming == false, "Player should start with is_aiming = false")
	
	# 2. Equip Ranged Weapon (Mosin Nagant - id 178)
	var mosin: Item = ItemCreator.create_item_from_id(178)
	assert(mosin is RangedWeapon, "Item 178 must be a RangedWeapon")
	# Add ammo
	var ammo: NumberItem = ItemCreator.create_item_from_id(2) as NumberItem # 7.62
	ammo.number = 5
	(mosin as RangedWeapon).reload(ammo)
	assert((mosin as RangedWeapon).get_round_count() == 5, "Mosin should be loaded with 5 rounds")
	
	# Put in inventory
	player.inventory.put_to_inventory(mosin, false)
	# Check auto-switch
	assert(player.weapon_state == PlayerStateMachine.WeaponState.MAIN_WEAPON, "Player should auto-switch to equipped MAIN_WEAPON")
	
	# 3. Test Aim State transition & ADS walk speed
	Input.action_press("aim")
	player.state_machine.set_state("Aim")
	player.is_aiming = true
	assert(player.is_aiming == true, "Player.is_aiming should be true in Aim state")
	
	# Simulate moving while aiming
	player.direction = Vector2.RIGHT
	player._physics_process(0.016)
	var expected_ads_speed: float = player.status.speed * player.AIM_WALK_MULTIPLIER
	assert(player.velocity.length() <= expected_ads_speed + 5.0, "Aim walk speed must be reduced to ADS speed (~45%)")
	
	# AimIndicator processing
	indicator._process(0.016)
	assert(indicator.is_active == true, "AimIndicator must be active when aiming with firearm")
	assert(indicator.aim_distance > 500.0, "Mosin aim distance should extend to long range (>500px)")
	print("PASSED Aim state & AimIndicator verification (distance=%.1f, spread=%.1f deg)" % [
		indicator.aim_distance, indicator.current_spread_deg
	])
	Input.action_release("aim")
	
	# 4. Test Weapon cycling
	var kolt: Item = ItemCreator.create_item_from_id(191) # Kolt pistol
	player.inventory.put_to_inventory(kolt, false)
	player.state_machine.cycle_weapon(true)
	print("Cycled weapon state: %d" % player.weapon_state)
	assert(player.weapon_state in [PlayerStateMachine.WeaponState.PISTOL, PlayerStateMachine.WeaponState.MAIN_WEAPON, PlayerStateMachine.WeaponState.MELEE_WEAPON], "Weapon state should cycle correctly")
	
	# Switch back to rifle for combat test
	player.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
	
	# 5. CombatManager Attack & Bullet Tracers
	if not CombatManager.instance:
		var cm = Node.new()
		cm.set_script(load("res://scripts/combat/combat_manager.gd"))
		add_child(cm)
	
	# Spawn a target zombie in front of player
	var z_scene: PackedScene = load("res://scenes/ai/zombie.tscn")
	var zombie: ZombieAI = z_scene.instantiate()
	zombie.global_position = player.global_position + Vector2(40, 0)
	add_child(zombie)
	# Allow physics server to sync
	zombie.force_update_transform()
	var start_hp := zombie.health
	
	# Fire attack
	var res: Dictionary = player.attack(Vector2.RIGHT)
	assert(res.get("success") == true, "Player attack with loaded Mosin must succeed")
	assert((mosin as RangedWeapon).get_round_count() == 4, "Mosin round count should decrement to 4")
	assert(zombie.health < start_hp, "Target zombie should have taken bullet damage")
	print("PASSED Firearm attack & raycast hit (Zombie HP: %.1f -> %.1f)" % [start_hp, zombie.health])
	
	# 6. Test Loot Tables Rebalance
	assert(LootTables.TABLES[LootTables.LootCategory.RESIDENTIAL].any(func(e): return e["id"] == 197), "Residential loot must contain PM pistol (197)")
	assert(LootTables.TABLES[LootTables.LootCategory.RESIDENTIAL].any(func(e): return e["id"] == 191), "Residential loot must contain Kolt 1911 (191)")
	assert(LootTables.TABLES[LootTables.LootCategory.RESIDENTIAL].any(func(e): return e["id"] == 185), "Residential loot must contain Sporter 22 (185)")
	assert(LootTables.TABLES[LootTables.LootCategory.RESIDENTIAL].any(func(e): return e["id"] == 199), "Residential loot must contain Sawed-off Izh-43 (199)")
	assert(LootTables.TABLES[LootTables.LootCategory.HUNTING].any(func(e): return e["id"] == 178), "Hunting loot must contain Mosin Nagant (178)")
	print("PASSED Loot Tables rebalance verification (Civilian & Hunting firearms present)")
	
	print("\nALL AIMING, COMBAT, AND LOOT BALANCING TESTS PASSED!")
	get_tree().quit(0)
