extends Node

## Comprehensive Test Suite for Evacuation Keycard (Item 202), Character Loot Persistence,
## Loaded Ammo & Attachments, Perk Progression, and World Migration.

func _ready() -> void:
	print("==================================================")
	print("STARTING TEST: EVACUATION KEYCARD & FULL LOOT PERSISTENCE")
	print("==================================================")
	
	# --------------------------------------------------------------------------
	# 1. Test Keycard Creation and Context Action
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: Keycard Creation & Context Action ---")
	var keycard: Item = ItemCreator.create_item_from_id(202)
	assert(keycard != null, "Item 202 (Evacuation Keycard) must be creatable")
	assert(keycard.get_item_id() == 202, "Keycard ID must be 202")
	assert(keycard.get_item_name() == "Evacuation Keycard", "Keycard item_name must match")
	print("  [PASS] Item 202 Evacuation Keycard created successfully.")
	
	var options := ItemActionTable.create_options(keycard)
	var has_locate_action := false
	for opt in options:
		if opt.name == 'Locate Extraction Boat':
			has_locate_action = true
			break
	assert(has_locate_action, "Keycard must provide 'Locate Extraction Boat' context action")
	print("  [PASS] 'Locate Extraction Boat' action available in inventory context menu.")

	# --------------------------------------------------------------------------
	# 2. Test Player Setup with Complex Loot (Weapon, Ammo, Attachments, Backpack)
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: Complex Weapon & Loot Preparation ---")
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate()
	player.add_to_group("player")
	add_child(player)
	
	# Give player keycard
	player.inventory.put_to_inventory(keycard)
	assert(player.inventory.has_item(202), "Player must hold Keycard")

	# Equip AK-74 with loaded ammo and attachments
	var ak: RangedWeapon = ItemCreator.create_item_from_id(165) as RangedWeapon # AK-74
	ak.durability = 88.0
	
	var ammo_545: NumberItem = ItemCreator.create_item_from_id(15) as NumberItem # 5.45x39 ammo
	ammo_545.number = 28
	ak.round = ammo_545
	
	var scope: Item = ItemCreator.create_item_from_id(36) # ACOG Scope
	var silencer: Item = ItemCreator.create_item_from_id(41) # 5.45 Silencer
	ak.scope = scope
	ak.silencer = silencer
	
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] = ak
	
	# Equip Backpack with secondary weapon and supplies inside
	var backpack: Gear = ItemCreator.create_item_from_id(145) as Gear # Hunting Backpack (5 slots)
	var colt: RangedWeapon = ItemCreator.create_item_from_id(190) as RangedWeapon # Colt 1911
	var colt_ammo: NumberItem = ItemCreator.create_item_from_id(12) as NumberItem # .45 ACP ammo
	colt_ammo.number = 7
	colt.round = colt_ammo
	
	backpack.slots[0] = colt
	var beans: Item = ItemCreator.create_item_from_id(1) # Canned beans
	var bandage: Item = ItemCreator.create_item_from_id(39) # Bandage
	backpack.slots[1] = beans
	backpack.slots[2] = bandage
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.BACKPACK] = backpack
	
	# Setup PerkManager progression
	PerkManager.reset()
	PerkManager.score = 250
	PerkManager.perk_points = 2
	PerkManager.unlock_perk("sprinter")
	PerkManager.unlock_perk("camel")
	assert(PerkManager.has_perk("sprinter"), "Sprinter must be unlocked")
	assert(PerkManager.has_perk("camel"), "Camel must be unlocked")
	
	# Modify player stats
	player.status.health = 82.5
	player.status.hunger = 91.0
	player.status.thirst = 94.0
	player.status.temperature = 98.0
	print("  [PASS] Player equipped with AK-74 (28 rounds, ACOG, Silencer), Backpack (Colt, food, bandages), and Perks.")

	# --------------------------------------------------------------------------
	# 3. Test Extraction Boat Interaction & Keycard Consumption
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: Extraction Boat Interaction & Evacuation ---")
	var boat_scene: PackedScene = load("res://environment/objects/extraction_boat.tscn")
	var boat: ExtractionBoat = boat_scene.instantiate()
	boat.global_position = Vector2(500, 500)
	add_child(boat)
	
	# Trigger Locate action
	ItemActionTable.locate_extraction_boat(keycard)
	
	# Evacuate via boat
	boat.interact_with_boat()
	assert(not player.inventory.has_item(202), "Keycard must be consumed upon evacuation")
	assert(SaveManager.has_character_profile(), "Character profile must be archived for next world")
	print("  [PASS] Keycard consumed and character profile saved!")

	# --------------------------------------------------------------------------
	# 4. Test Spawning in New World with Full Loot & Perk Restoration
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: New World Deployment & Gear Verification ---")
	var profile: Dictionary = SaveManager.load_character_profile()
	assert(profile.has("perks"), "Profile must contain serialized perks")
	
	# Create fresh player simulating arrival on brand new procedural island
	var new_world_player: Player = player_scene.instantiate()
	add_child(new_world_player)
	new_world_player.deserialize(profile)
	
	# Restore perks in new world
	PerkManager.reset()
	PerkManager.deserialize(profile["perks"])
	
	# Verify Health & Status
	assert(is_equal_approx(new_world_player.status.health, 82.5), "Health must match 82.5")
	assert(is_equal_approx(new_world_player.status.hunger, 91.0), "Hunger must match 91.0")
	assert(is_equal_approx(new_world_player.status.thirst, 94.0), "Thirst must match 94.0")
	assert(is_equal_approx(new_world_player.status.temperature, 98.0), "Temperature must match 98.0")
	print("  [PASS] Health, hunger, thirst, temperature preserved perfectly.")
	
	# Verify Primary Weapon & Loaded Ammo & Attachments
	var restored_ak: Item = new_world_player.inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON]
	assert(restored_ak != null and restored_ak is RangedWeapon, "Primary weapon must be restored")
	var r_ak := restored_ak as RangedWeapon
	assert(r_ak.get_item_id() == 165, "Weapon must be AK-74")
	assert(is_equal_approx(r_ak.durability, 88.0), "Durability must be preserved at 88.0")
	assert(r_ak.get_round_count() == 28, "Loaded ammo count must be exactly 28 rounds (got %d)" % r_ak.get_round_count())
	assert(is_instance_valid(r_ak.round) and r_ak.round.get_item_id() == 15, "Loaded ammo must be 5.45x39 (id 15)")
	assert(is_instance_valid(r_ak.scope) and r_ak.scope.get_item_id() == 36, "ACOG Scope (id 36) must remain attached")
	assert(is_instance_valid(r_ak.silencer) and r_ak.silencer.get_item_id() == 41, "5.45 Silencer (id 41) must remain attached")
	print("  [PASS] AK-74 restored with exact 28 rounds, ACOG Scope, and Silencer attached!")
	
	# Verify Backpack and Internal Items (Colt inside backpack)
	var restored_bp: Item = new_world_player.inventory.equipment_slots[PlayerInventory.EquipmentType.BACKPACK]
	assert(restored_bp != null and restored_bp is Gear, "Backpack must be restored")
	var r_bp := restored_bp as Gear
	assert(r_bp.get_item_id() == 145, "Backpack must be Hunting Backpack")
	
	var r_colt = r_bp.slots[0] as RangedWeapon
	assert(r_colt != null and r_colt.get_item_id() == 190, "Colt 1911 must be inside backpack slot 0")
	assert(r_colt.get_round_count() == 7, "Colt inside backpack must have 7 rounds loaded (got %d)" % r_colt.get_round_count())
	assert(r_bp.slots[1] != null and r_bp.slots[1].get_item_id() == 1, "Canned beans must be inside slot 1")
	assert(r_bp.slots[2] != null and r_bp.slots[2].get_item_id() == 39, "Bandages must be inside slot 2")
	print("  [PASS] Backpack restored with Colt 1911 (7 rounds loaded), canned food, and medical supplies!")
	
	# Verify Perk Progression
	assert(PerkManager.has_perk("sprinter"), "Sprinter perk must be active in new world")
	assert(PerkManager.has_perk("camel"), "Camel perk must be active in new world")
	assert(PerkManager.score == 250, "Score must be 250 in new world")
	print("  [PASS] Perk progression (Sprinter, Camel, Score 250) successfully restored!")
	
	# Clean up saved profile
	SaveManager.clear_character_profile()
	assert(not SaveManager.has_character_profile(), "Profile must be cleanly deleted")
	
	print("\n==================================================")
	print("ALL EVACUATION & PERSISTENCE VERIFICATIONS PASSED! CODE 0")
	print("==================================================")
	get_tree().quit(0)
