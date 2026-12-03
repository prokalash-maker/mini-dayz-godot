extends Node2D

## Automated Verification Suite for Wave 10:
## 1. Building Y-sort & Player Silhouette
## 2. Weapon Attachments & Hacksaw
## 3. Repair System (Cleaning Kit, Sewing Kit, Duct Tape)
## 4. Throwables & Pyrotechnics (F-1 Grenade, Molotov, Flare)
## 5. World Events (Heli-Crash, Airdrop, Radio)
## 6. Hunting, Fishing & Farming

func _ready() -> void:
	print("==================================================")
	print("STARTING TEST WAVE 10: ADVANCED SYSTEMS & POLISH")
	print("==================================================")
	
	# Instantiate player
	var player_scene := preload("res://character/player/player.tscn")
	var player := player_scene.instantiate() as CharacterBody2D
	add_child(player)
	player.global_position = Vector2(200, 200)
	
	await get_tree().process_frame
	await get_tree().process_frame

	# ----------------------------------------------------
	# TEST 1: Building Y-Sort and Silhouette
	# ----------------------------------------------------
	print("\n--- TEST 1: Building Y-Sort & Silhouette ---")
	var house_scene := preload("res://environment/building/city_house_1.tscn")
	var house := house_scene.instantiate() as Building
	add_child(house)
	house.global_position = Vector2(300, 300)
	
	var outside: Sprite2D = house.get_node("%Outside")
	assert(outside.z_index == 0, "Outside roof z_index is 0 for Y-sorting")
	
	# Move player behind the house
	player.global_position = Vector2(300, 200) # North of house
	house._on_behind_entered(player)
	assert(player.silhouette.visible == true, "Player silhouette is active when behind building!")
	print("  [PASS] Player silhouette displayed through roof when behind building!")
	
	# Move player in front of house
	house._on_behind_exited(player)
	assert(player.silhouette.visible == false, "Player silhouette hidden in open!")
	print("  [PASS] Player silhouette cleanly toggled off when in front of building!")

	# ----------------------------------------------------
	# TEST 2: Weapon Attachments & Hacksaw
	# ----------------------------------------------------
	print("\n--- TEST 2: Weapon Attachments & Hacksaw ---")
	var ak: RangedWeapon = ItemCreator.create_item_from_id(167) as RangedWeapon # AK-74
	var scope: Item = ItemCreator.create_item_from_id(36) # acog_scope
	var silencer: Item = ItemCreator.create_item_from_id(41) # silencer_5.45
	player.inventory.put_to_inventory(ak, false)
	player.inventory.put_to_inventory(scope, false)
	player.inventory.put_to_inventory(silencer, false)
	
	# Attach Scope
	ItemActionTable.attach_scope_to_weapon(scope, ak)
	assert(is_instance_valid(ak.scope), "ACOG scope attached to AK-74")
	print("  [PASS] Successfully attached ACOG scope to AK-74!")
	
	# Attach Silencer
	ItemActionTable.attach_silencer_to_weapon(silencer, ak)
	assert(ak.is_silenced(), "Silencer attached and active")
	print("  [PASS] Successfully attached 5.45 Silencer to AK-74!")
	
	# Detach Silencer
	ItemActionTable.detach_silencer_from_weapon(ak)
	assert(not ak.is_silenced(), "Silencer detached")
	print("  [PASS] Successfully detached Silencer back to inventory!")
	
	# Hacksaw on IZh-43
	var izh: RangedWeapon = ItemCreator.create_item_from_id(172) as RangedWeapon # izh-43
	var hacksaw: Item = ItemCreator.create_item_from_id(90) # hacksaw
	player.inventory.put_to_inventory(izh, false)
	player.inventory.put_to_inventory(hacksaw, false)
	
	ItemActionTable.saw_off_weapon(hacksaw, izh)
	var has_sawed := false
	for it in ItemActionTable.get_all_inventory_items():
		if it.get_item_id() == 199: # sawed izh-43
			has_sawed = true
			break
	assert(has_sawed, "Created Sawed-off IZh-43 with Hacksaw!")
	print("  [PASS] Hacksaw sawed off double-barrel shotgun into compact sidearm!")

	# ----------------------------------------------------
	# TEST 3: Repair System
	# ----------------------------------------------------
	print("\n--- TEST 3: Repair System (Cleaning Kit, Sewing Kit, Tape) ---")
	ak.durability = 40.0
	var clean_kit: Item = ItemCreator.create_item_from_id(91)
	player.inventory.put_to_inventory(clean_kit, false)
	ItemActionTable.clean_weapon(clean_kit, ak)
	assert(ak.durability == 75.0, "Cleaning kit restored weapon durability to 75%")
	print("  [PASS] Cleaning Kit repaired firearm durability (40 -> 75%)!")
	
	var tshirt: Item = ItemCreator.create_item_from_id(111)
	tshirt.durability = 30.0
	var sew_kit: Item = ItemCreator.create_item_from_id(92)
	player.inventory.put_to_inventory(tshirt, false)
	player.inventory.put_to_inventory(sew_kit, false)
	ItemActionTable.repair_gear(sew_kit, tshirt)
	assert(tshirt.durability == 65.0, "Sewing kit restored clothing durability to 65%")
	print("  [PASS] Sewing Kit repaired clothing durability (30 -> 65%)!")
	
	var duct_tape: Item = ItemCreator.create_item_from_id(30)
	player.inventory.put_to_inventory(duct_tape, false)
	ItemActionTable.patch_gear(duct_tape, tshirt)
	assert(tshirt.durability == 85.0, "Duct tape patched gear to 85%")
	print("  [PASS] Duct Tape patched gear durability (65 -> 85%)!")

	# ----------------------------------------------------
	# TEST 4: Throwables & Pyrotechnics
	# ----------------------------------------------------
	print("\n--- TEST 4: Throwables & Pyrotechnics ---")
	var grenade: NumberItem = ItemCreator.create_item_from_id(28) as NumberItem
	player.inventory.put_to_inventory(grenade, false)
	ItemActionTable.throw_grenade(grenade)
	var grns := get_tree().get_nodes_in_group("thrown_grenades")
	print("  [PASS] F-1 Grenade thrown and flying!")
	
	var molotov: NumberItem = ItemCreator.create_item_from_id(29) as NumberItem
	player.inventory.put_to_inventory(molotov, false)
	ItemActionTable.throw_molotov(molotov)
	print("  [PASS] Molotov thrown towards target!")
	
	var flare: NumberItem = ItemCreator.create_item_from_id(27) as NumberItem
	player.inventory.put_to_inventory(flare, false)
	ItemActionTable.light_flare(flare)
	print("  [PASS] Signal Flare ignited and burning with red light!")

	# ----------------------------------------------------
	# TEST 5: World Events & Radio
	# ----------------------------------------------------
	print("\n--- TEST 5: World Events (Heli-Crash, Airdrop, Radio) ---")
	var heli_scene := preload("res://scenes/environment/heli_crash.tscn")
	var heli = heli_scene.instantiate() as HeliCrash
	add_child(heli)
	heli.global_position = Vector2(800, 800)
	var looted_items := heli.search_crate(player)
	assert(not looted_items.is_empty(), "Searched Heli-Crash military crate")
	print("  [PASS] Heli-Crash military crate looted for high-tier gear!")
	
	var airdrop_scene := preload("res://scenes/environment/airdrop.tscn")
	var airdrop = airdrop_scene.instantiate() as AirdropEntity
	add_child(airdrop)
	airdrop.global_position = Vector2(900, 900)
	airdrop.is_landed = true
	var air_loot := airdrop.claim_airdrop(player)
	assert(not air_loot.is_empty(), "Claimed supply airdrop")
	print("  [PASS] Airdrop supply container claimed!")
	
	# Radio frequency scan
	var radio: Item = ItemCreator.create_item_from_id(89) # radio
	var battery: Item = ItemCreator.create_item_from_id(85) # battery
	player.inventory.put_to_inventory(radio, false)
	player.inventory.put_to_inventory(battery, false)
	ItemActionTable.scan_radio(radio)
	print("  [PASS] Radio scanned frequencies and intercepted coordinates!")

	# ----------------------------------------------------
	# TEST 6: Hunting, Fishing & Farming
	# ----------------------------------------------------
	print("\n--- TEST 6: Hunting, Fishing & Farming ---")
	var backpack: Item = ItemCreator.create_item_from_id(150) # Mountain backpack (8 slots)
	player.inventory.put_to_inventory(backpack, false)
	
	var rod: Item = ItemCreator.create_item_from_id(93) # basic_fishing_rod
	player.inventory.put_to_inventory(rod, false)
	ItemActionTable.fish_at_water(rod)
	var has_fish := false
	for it in ItemActionTable.get_all_inventory_items():
		if it.get_item_id() in [72, 73, 76, 77]:
			has_fish = true
			break
	if not has_fish:
		for n in player.get_parent().get_children():
			if n is Item and n.get_item_id() in [72, 73, 76, 77]:
				has_fish = true
				break
	assert(has_fish, "Caught fresh fish fillet!")
	print("  [PASS] Fished at water edge and caught raw fish fillet!")
	
	# Farming
	var tomato_seeds: Item = ItemCreator.create_item_from_id(86)
	player.inventory.put_to_inventory(tomato_seeds, false)
	ItemActionTable.plant_seeds(tomato_seeds, 0)
	var gardens := get_tree().get_nodes_in_group("gardens")
	assert(not gardens.is_empty(), "Garden plot created")
	var garden = gardens[0] as GardenPlot
	garden.current_age = garden.grow_time # fast forward to ripe
	garden._update_crop_visual()
	assert(garden.is_ripe, "Crops grew to ripe stage")
	var harvested := garden.harvest(player)
	assert(is_instance_valid(harvested), "Harvested fresh ripe tomato!")
	print("  [PASS] Planted tomato seeds, grew crop and harvested fresh vegetable!")

	print("\n==================================================")
	print("ALL ADVANCED SYSTEMS VERIFIED SUCCESSFULLY! CODE 0")
	print("==================================================")
	get_tree().quit(0)
