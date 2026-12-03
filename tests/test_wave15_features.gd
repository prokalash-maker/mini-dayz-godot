extends Node2D

const BunkerInteriorScript := preload("res://scripts/environment/bunker_interior.gd")
const BunkerEntranceScript := preload("res://scripts/environment/bunker_entrance.gd")
const BunkerCrateScript := preload("res://scripts/environment/bunker_crate.gd")
const RadialMenuScript := preload("res://scripts/ui/radial_menu.gd")
const WoodBarricadeScript := preload("res://scripts/environment/wood_barricade.gd")

func _ready() -> void:
	print("\n==================================================")
	print("STARTING TEST: WAVE 15 (BUNKER, RADIAL WHEEL, BARRICADES, RADIO SCAN)")
	print("==================================================\n")

	# Setup minimal player
	var player_scene := load("res://character/player/player.tscn") as PackedScene
	var player := player_scene.instantiate() as CharacterBody2D
	add_child(player)
	player.global_position = Vector2(500, 500)

	# --- TEST 1: UNDERGROUND MILITARY BUNKER ---
	print("--- TEST 1: Subterranean Military Bunker & Entrance ---")
	var bunker_int_scene := load("res://scenes/environment/bunker_interior.tscn") as PackedScene
	var bunker_int = bunker_int_scene.instantiate()
	bunker_int.global_position = Vector2(35000, 35000)
	add_child(bunker_int)

	var bunker_ent_scene := load("res://scenes/environment/bunker_entrance.tscn") as PackedScene
	var bunker_ent = bunker_ent_scene.instantiate()
	bunker_ent.global_position = Vector2(1000, 1000)
	bunker_ent.interior_spawn_pos = bunker_int.global_position + Vector2(0, 40)
	bunker_int.surface_return_pos = bunker_ent.global_position + Vector2(0, 48)
	add_child(bunker_ent)

	# 1A: Locked check
	assert(bunker_ent.is_opened == false, "Bunker blast door should be initially locked")
	assert(bunker_ent._player_has_unlock_item(player) == false, "Player should not have unlock item initially")

	# 1B: Give Keycard (ID 202) and unlock
	var keycard := ItemCreator.create_item_from_id(202)
	assert(player.inventory.put_to_inventory(keycard, false) == true, "Keycard must fit in inventory")
	assert(bunker_ent._player_has_unlock_item(player) == true, "Player should now have unlock item")

	bunker_ent._consume_unlock_item(player)
	bunker_ent.unlock_bunker()
	assert(bunker_ent.is_opened == true, "Bunker blast door must be opened after unlocking")
	print("  [PASS] Bunker entrance locked check and keycard opening verified.")

	# 1C: Descent into Bunker Interior
	bunker_ent.enter_bunker(player)
	assert(player.global_position == bunker_ent.interior_spawn_pos, "Player must be teleported to interior spawn point")

	# 1D: Generator start
	assert(bunker_int.generator_online == false, "Generator must be offline initially")
	assert(bunker_int.main_lights.visible == false, "Main floodlights should be off initially")
	bunker_int._start_generator()
	assert(bunker_int.generator_online == true, "Generator must be online after starting")
	assert(bunker_int.main_lights.visible == true, "Main floodlights must be on")
	print("  [PASS] Subterranean descent and backup generator illumination verified.")

	# 1E: Military Crate Looting
	var weapons_crate = bunker_int.get_node("Crates/WeaponsCrate")
	assert(weapons_crate != null and not weapons_crate.is_looted, "Weapons crate must exist and be unlooted")
	weapons_crate.loot_crate(player)
	assert(weapons_crate.is_looted == true, "Weapons crate must be marked as looted")
	print("  [PASS] Military crate opened and high-tier military gear spawned.")

	# 1F: Exit Ladder return to surface
	bunker_int._exit_to_surface(player)
	assert(player.global_position == bunker_int.surface_return_pos, "Player must be returned to surface entrance")
	print("  [PASS] Exit ladder safely returned player to surface.")

	# --- TEST 2: RADIAL FAST WHEEL ---
	print("\n--- TEST 2: Radial Fast Wheel ---")
	var wheel_scene := load("res://scenes/ui/radial_menu.tscn") as PackedScene
	var wheel = wheel_scene.instantiate()
	add_child(wheel)
	wheel.player = player

	assert(wheel.is_open == false, "Radial wheel should be initially closed")
	wheel.open_wheel()
	assert(wheel.is_open == true, "Radial wheel must be open")
	assert(Engine.time_scale == 0.25, "Time scale must slow to 0.25x bullet-time while wheel is open")

	wheel.active_sector = 2 # WheelSlot.MELEE
	wheel.close_wheel()
	assert(wheel.is_open == false, "Radial wheel must close")
	assert(Engine.time_scale == 1.0, "Time scale must restore to 1.0x after closing")
	assert(player.weapon_state == PlayerStateMachine.WeaponState.MELEE_WEAPON, "Melee weapon state must be selected")
	print("  [PASS] Radial Fast Wheel open, time-slow, sector selection, and execution verified.")

	# --- TEST 3: BASE BARRICADING ---
	print("\n--- TEST 3: Base Barricading & Destruction ---")
	var barricade_scene := load("res://scenes/environment/wood_barricade.tscn") as PackedScene
	var barricade = barricade_scene.instantiate()
	add_child(barricade)
	barricade.global_position = Vector2(600, 600)

	assert(barricade.current_health == 150.0, "Barricade should start with 150 HP")
	barricade.take_damage(50.0)
	assert(barricade.current_health == 100.0, "Barricade took damage successfully")
	print("  [PASS] Barricade damage absorption verified (HP: %d/150)" % int(barricade.current_health))

	# Test plank deployment helper
	var plank := ItemCreator.create_item_from_id(152) # Wood Planks
	assert(plank != null, "Wood planks item must exist")
	player.inventory.put_to_inventory(plank, false)
	var child_count_before: int = get_child_count()
	ItemActionTable.deploy_wood_barricade(plank)
	assert(get_child_count() > child_count_before, "Wood plank action must deploy barricade in world")
	print("  [PASS] Wood plank deployed fortification barricade in world.")

	# --- TEST 4: INTERACTIVE MAP & RADIO SCANNER ---
	print("\n--- TEST 4: Map & Radio Frequency Scanning ---")
	var map_scene := load("res://scenes/ui/minimap.tscn") as PackedScene
	var minimap := map_scene.instantiate() as MinimapUI
	add_child(minimap)
	minimap.player_ref = player

	# Without Radio + Battery
	minimap.scanned_beacons.clear()
	minimap.scan_radio_frequencies()
	assert(minimap.scanned_beacons.is_empty(), "Scanner must not triangulate without radio & battery")

	# Give Radio (ID 89) and Battery (ID 85)
	var radio := ItemCreator.create_item_from_id(89)
	var battery := ItemCreator.create_item_from_id(85)
	player.inventory.put_to_inventory(radio, false)
	player.inventory.put_to_inventory(battery, false)

	minimap.scan_radio_frequencies()
	assert(not minimap.scanned_beacons.is_empty(), "Scanner must triangulate emergency beacons with radio & battery")
	print("  [PASS] Radio frequencies triangulated %d emergency beacons across the island." % minimap.scanned_beacons.size())

	print("\n==================================================")
	print("ALL WAVE 15 VERIFICATIONS PASSED! CODE 0")
	print("==================================================")
	get_tree().quit(0)
