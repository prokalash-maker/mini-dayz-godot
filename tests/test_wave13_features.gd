extends Node

func _ready() -> void:
	print("==================================================")
	print("STARTING TEST: WAVE 13 (SPLITTING AXE, SECRET POIs, GROUND SPRITES)")
	print("==================================================")
	
	_test_splitting_axe()
	_test_secret_pois()
	_test_ground_visuals()
	
	print("==================================================")
	print("ALL WAVE 13 VERIFICATIONS PASSED! CODE 0")
	print("==================================================")
	get_tree().quit(0)

func _test_splitting_axe() -> void:
	print("\n--- TEST 1: ID 155 Splitting Axe ---")
	var axe = ItemCreator.create_item_from_id(155)
	assert(axe != null, "Splitting Axe must be created")
	assert(axe is MeleeWeapon, "Must be MeleeWeapon")
	assert(axe.get_item_name() == "Splitting Axe", "Name must match")
	assert(axe.resource.crit_chance == 0.35, "Crit chance 0.35")
	assert(axe.resource.min_damage == 54, "Min damage 54")
	print("  [PASS] Splitting Axe properties verified.")
	
	# Test tree chopping interaction with Splitting Axe
	var tree_scene = preload("res://environment/objects/tree.tscn").instantiate()
	add_child(tree_scene)
	assert(tree_scene._hp == 5, "Tree HP starts at 5")
	
	# Mock player with splitting axe equipped
	var player = CharacterBody2D.new()
	player.add_to_group("player")
	var inv = preload("res://character/player/inventory.gd").new()
	player.set("inventory", inv)
	inv.equipment_slots.resize(10)
	inv.equipment_slots[PlayerInventory.EquipmentType.MELEE_WEAPON] = axe
	add_child(player)
	
	var chop_interact = tree_scene.get_node_or_null("ChopInteraction")
	if chop_interact:
		# Splitting axe deals power=2 per chop
		chop_interact._on_interact() # hp 5 -> 3
		assert(tree_scene._hp == 3, "Splitting axe dealt 2 chop damage! HP now 3")
		chop_interact._on_interact() # hp 3 -> 1
		assert(tree_scene._hp == 1, "Splitting axe dealt 2 chop damage! HP now 1")
		chop_interact._on_interact() # hp 1 -> 0 (felled in 3 hits!)
		assert(tree_scene.is_felled(), "Tree felled after 3 chops!")
		print("  [PASS] Tree chopping with Splitting Axe (power=2, 3 hits to fell) verified.")

func _test_secret_pois() -> void:
	print("\n--- TEST 2: Secret POI Monuments ---")
	
	# Test Monolith Site
	var monolith = preload("res://scenes/environment/monolith_site.tscn").instantiate()
	add_child(monolith)
	var player = CharacterBody2D.new()
	player.add_to_group("player")
	add_child(player)
	
	PlayerStatus.health = 20.0
	PlayerStatus.temperature = 10.0
	PlayerStatus.is_bleeding = true
	PlayerStatus.is_sick = true
	
	monolith.activate_monolith(player)
	assert(monolith.is_activated, "Monolith activated")
	assert(PlayerStatus.temperature == 100.0, "Body temperature warmed to 100")
	assert(PlayerStatus.is_bleeding == false, "Bleeding stopped")
	assert(PlayerStatus.is_sick == false, "Sickness cured")
	print("  [PASS] Monolith Joy Block healed and warmed player.")
	
	# Test Radio Site
	var radio_site = preload("res://scenes/environment/radio_site.tscn").instantiate()
	add_child(radio_site)
	radio_site.loot_radio(player)
	assert(radio_site.is_looted, "Radio transmitter site looted")
	print("  [PASS] DayZ Radio Transmitter monument looted.")
	
	# Test Secret Tank
	var tank = preload("res://scenes/environment/secret_tank.tscn").instantiate()
	add_child(tank)
	assert(tank.has_node("Sprite2D"), "Tank has sprite")
	assert(tank.has_node("StaticBody2D"), "Tank has collision")
	print("  [PASS] Secret T-72 Tank wreck verified.")
	
	# Test Biowaste
	var bio = preload("res://scenes/environment/biowaste_zone.tscn").instantiate()
	add_child(bio)
	assert(bio.has_node("RadiationArea"), "Biowaste has radiation area")
	assert(bio.has_node("PointLight2D"), "Biowaste glows green")
	print("  [PASS] Biowaste toxic zone verified.")

func _test_ground_visuals() -> void:
	print("\n--- TEST 3: Ground Lying Sprites ---")
	
	# MainWeapon AK-74 on ground
	var ak = ItemCreator.create_item_from_id(167)
	add_child(ak)
	assert(ak.hframes == 4 and ak.vframes == 16 and ak.frame == 39, "AK-74 lying sprite is frame 39 (hframes=4, vframes=16)")
	print("  [PASS] AK-74 lying sprite frame 39 verified.")
	
	# Pistol Colt 1911 on ground
	var colt = ItemCreator.create_item_from_id(191)
	add_child(colt)
	assert(colt.hframes == 4 and colt.vframes == 7 and colt.frame == 24, "Colt 1911 lying sprite is frame 24 (hframes=4, vframes=7)")
	print("  [PASS] Colt 1911 lying sprite frame 24 verified.")
	
	# Melee Splitting Axe on ground
	var axe = ItemCreator.create_item_from_id(155)
	add_child(axe)
	assert(axe.hframes == 4 and axe.vframes == 17 and axe.frame == 39, "Splitting axe lying sprite is frame 39 (hframes=4, vframes=17)")
	print("  [PASS] Splitting Axe lying sprite frame 39 verified.")
	
	# Gear Press Vest on ground
	var vest = ItemCreator.create_item_from_id(141)
	add_child(vest)
	assert(vest.hframes == 4 and vest.vframes == 11 and vest.frame == 39, "Press Vest lying sprite is frame 39 (hframes=4, vframes=11)")
	print("  [PASS] Press Vest lying sprite frame 39 verified.")
	
	# NumberItem (e.g. Ammo 5.45) on ground
	var ammo = ItemCreator.create_item_from_id(0)
	add_child(ammo)
	assert(ammo.hframes == 1 and ammo.vframes == 1 and ammo.frame == 0, "Ammo uses single icon texture (hframes=1, frame=0)")
	print("  [PASS] NumberItem single icon texture verified.")
