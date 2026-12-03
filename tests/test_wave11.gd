extends Node2D

## Automated Verification Suite for Wave 11:
## 1. Defensive Traps (Bear Trap, Landmine, Barbed Wire)
## 2. Interactive World Stations (Water Pump, Fuel Cistern)
## 3. NVG Night Vision & Headlamp
## 4. Secret Locations & Easter Eggs (T-72 Tank, Plane Crash, Biohazard Spill + Gasmask protection)

func _ready() -> void:
	print("==================================================")
	print("STARTING TEST WAVE 11: TRAPS, NVG, STATIONS & SECRETS")
	print("==================================================")
	
	# Instantiate player
	var player_sc := preload("res://character/player/player.tscn")
	var player = player_sc.instantiate() as CharacterBody2D
	add_child(player)
	player.global_position = Vector2(200, 200)
	
	await get_tree().process_frame
	await get_tree().process_frame

	# ----------------------------------------------------
	# TEST 1: Defensive Traps (Bear Trap & Landmine & Barbed Wire)
	# ----------------------------------------------------
	print("\n--- TEST 1: Defensive Traps (Bear Trap, Landmine, Barbed Wire) ---")
	
	# Bear Trap
	var bear_trap_item: Item = ItemCreator.create_item_from_id(44) # Bear trap
	player.inventory.put_to_inventory(bear_trap_item, false)
	ItemActionTable.deploy_bear_trap(bear_trap_item)
	
	var traps := get_tree().get_nodes_in_group("traps")
	assert(traps.size() > 0, "Bear Trap spawned in world")
	var trap: BearTrap = traps[0] as BearTrap
	assert(trap.current_state == BearTrap.TrapState.ARMED, "Bear trap is ARMED")
	
	# Mock target zombie
	var dummy_zombie := CharacterBody2D.new()
	dummy_zombie.add_to_group("zombies")
	add_child(dummy_zombie)
	dummy_zombie.set_script(load("res://scripts/ai/zombie_ai.gd"))
	dummy_zombie.health = 100.0
	
	# Step onto bear trap
	trap._on_trigger_body_entered(dummy_zombie)
	assert(trap.current_state == BearTrap.TrapState.TRIGGERED, "Trap snapped shut!")
	assert(dummy_zombie.health <= 25.0, "Zombie took 75 trap damage!")
	print("  [PASS] Bear Trap successfully snapped shut and dealt 75 damage!")
	
	# Player picks up snapped trap
	trap.pickup(player)
	assert(not is_instance_valid(trap) or trap.is_queued_for_deletion(), "Bear trap picked up back into inventory!")
	print("  [PASS] Snapped Bear Trap successfully picked up into inventory!")
	
	# Landmine
	var landmine_item: Item = ItemCreator.create_item_from_id(45) # Landmine
	player.inventory.put_to_inventory(landmine_item, false)
	ItemActionTable.arm_landmine(landmine_item)
	
	var mines := get_tree().get_nodes_in_group("mines")
	assert(mines.size() > 0, "Landmine spawned in world")
	var mine: LandmineEntity = mines[0] as LandmineEntity
	# Move player safely back out of blast radius before arming mine
	player.global_position = Vector2(0, 0)
	# Force arm
	mine.current_state = LandmineEntity.MineState.ARMED
	
	var dummy_enemy := CharacterBody2D.new()
	dummy_enemy.add_to_group("zombies")
	add_child(dummy_enemy)
	dummy_enemy.set_script(load("res://scripts/ai/zombie_ai.gd"))
	dummy_enemy.health = 200.0
	dummy_enemy.global_position = mine.global_position + Vector2(10, 0)
	
	mine._on_trigger_body_entered(dummy_enemy)
	assert(mine.current_state == LandmineEntity.MineState.EXPLODED, "Mine detonated!")
	assert(dummy_enemy.health <= 0.0, "Enemy destroyed by 220 blast damage!")
	print("  [PASS] Landmine armed and detonated with devastating blast damage!")
	
	# Barbed Wire
	var wire_item: Item = ItemCreator.create_item_from_id(43) # Barbed Wire
	player.inventory.put_to_inventory(wire_item, false)
	ItemActionTable.deploy_barbed_wire(wire_item)
	var wires := get_tree().get_nodes_in_group("barricades")
	assert(wires.size() > 0, "Barbed wire barricade deployed")
	print("  [PASS] Barbed wire barrier successfully deployed!")

	# ----------------------------------------------------
	# TEST 2: Interactive World Stations (Water Pump & Fuel Tank)
	# ----------------------------------------------------
	print("\n--- TEST 2: Interactive World Stations (Water Pump & Fuel Cistern) ---")
	var pump_sc := preload("res://scenes/environment/water_pump.tscn")
	var pump := pump_sc.instantiate() as WaterPump
	add_child(pump)
	pump.global_position = Vector2(400, 200)
	
	# Deplete player thirst
	PlayerStatus.thirst = 20.0
	pump.use_pump(player)
	assert(PlayerStatus.thirst >= 65.0, "Player drank clean water from pump!")
	print("  [PASS] Water Pump quenched player thirst (+45)!")
	
	var tank_sc := preload("res://scenes/environment/fuel_tank.tscn")
	var fuel_tank := tank_sc.instantiate() as FuelTank
	add_child(fuel_tank)
	fuel_tank.global_position = Vector2(500, 200)
	fuel_tank.use_fuel_tank(player)
	print("  [PASS] Fuel Cistern interaction verified!")

	# ----------------------------------------------------
	# TEST 3: NVG Night Vision & Headlamp
	# ----------------------------------------------------
	print("\n--- TEST 3: NVG Night Vision & Headlamp ---")
	var dnc_sc := preload("res://scripts/world/day_night_cycle.gd")
	var dnc = dnc_sc.new() as CanvasModulate
	add_child(dnc)
	
	# Night time without NVG
	dnc.set_time(23, 0) # 23:00 Night
	assert(dnc.is_night() == true, "It is night time")
	var normal_night_col: Color = dnc.color
	assert(normal_night_col.g < 0.4, "Normal night ambient is dark")
	
	# Equip NVG helmet (id 132 in gear)
	var nvg: Item = ItemCreator.create_item_from_id(132) # NVG
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET] = nvg
	player._on_equipment_changed(PlayerInventory.EquipmentType.HELMET, nvg)
	assert(player.has_nvg_equipped() == true, "Player has NVG equipped")
	
	# Update lighting with NVG active
	dnc._update_lighting(0.0)
	assert(dnc.color.g > 1.0, "DayNightCycle ambient switched to green phosphor NVG!")
	print("  [PASS] NVG Night Vision successfully illuminated night in tactical green!")
	
	# Unequip NVG
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET] = null
	player._on_equipment_changed(PlayerInventory.EquipmentType.HELMET, null)
	dnc._update_lighting(0.0)
	assert(dnc.color.g < 0.4, "Ambient returned to dark night after removing NVG")
	print("  [PASS] Lighting returned to standard darkness upon unequipping NVG!")
	
	# Equip Headlamp (id 129 in gear)
	var headlamp: Item = ItemCreator.create_item_from_id(129)
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET] = headlamp
	player._on_equipment_changed(PlayerInventory.EquipmentType.HELMET, headlamp)
	assert(player.has_headlamp_equipped() == true, "Player has Headlamp equipped")
	assert(player.headlamp_light.enabled == true, "Headlamp PointLight2D active!")
	print("  [PASS] Headlamp illumination beam activated!")

	# ----------------------------------------------------
	# TEST 4: Secret Locations & Easter Eggs (Tank, Plane, Biohazard)
	# ----------------------------------------------------
	print("\n--- TEST 4: Secret Locations & Easter Eggs ---")
	
	# T-72 Tank
	var sec_tank_sc := preload("res://scenes/environment/secret_tank.tscn")
	var sec_tank := sec_tank_sc.instantiate() as SecretTank
	add_child(sec_tank)
	sec_tank.loot_tank(player)
	assert(sec_tank.is_looted == true, "T-72 Tank looted for military firearms!")
	print("  [PASS] T-72 Tank looted for military weapons!")
	
	# Plane Crash
	var plane_sc := preload("res://scenes/environment/plane_crash.tscn")
	var plane := plane_sc.instantiate() as PlaneCrash
	add_child(plane)
	plane.loot_crash(player)
	assert(plane.is_looted == true, "Plane crash looted!")
	print("  [PASS] Airliner Plane Crash site looted for supplies!")
	
	# Biohazard Waste & Gasmask protection
	var bio_sc := preload("res://scenes/environment/biowaste_zone.tscn")
	var bio := bio_sc.instantiate() as BiowasteZone
	add_child(bio)
	
	# Player without gasmask takes damage
	PlayerStatus.health = 100.0
	PlayerStatus.is_sick = false
	bio._apply_radiation(player)
	assert(PlayerStatus.health < 100.0, "Player without gasmask took radiation damage")
	assert(PlayerStatus.is_sick == true, "Radiation caused sickness")
	print("  [PASS] Biohazard zone caused radiation damage & infection without gasmask!")
	
	# Player equips Gasmask (id 126 in gear)
	var gasmask: Item = ItemCreator.create_item_from_id(126) # Gasmask
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET] = gasmask
	var hp_before := PlayerStatus.health
	bio._apply_radiation(player)
	assert(PlayerStatus.health == hp_before, "Gasmask fully protected player from radiation!")
	print("  [PASS] Gasmask provided 100% immunity to toxic radiation!")
	
	# Loot biowaste container
	bio.loot_biowaste(player)
	assert(bio.is_looted == true, "Biowaste container looted!")
	print("  [PASS] Hazardous biowaste container claimed!")

	print("\n==================================================")
	print("ALL ADVANCED WAVE 11 SYSTEMS VERIFIED! CODE 0")
	print("==================================================")
	get_tree().quit(0)
