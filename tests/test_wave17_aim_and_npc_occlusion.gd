extends Node

## TestWave17AimAndNpcOcclusion:
## 1. Verifies aiming is strictly tied to aim button (RMB / LT), with hidden laser when not aiming,
##    normal movement and sprint allowed when not aiming, and accurate aiming only on hold.
## 2. Verifies NPC building occlusion fix:
##    - Proper Y-sort hierarchy (AISpawner, LocationTemplate, Slots, Locations all y_sort_enabled = true).
##    - NPC standing in front of building renders on top (not occluded).
##    - NPC behind roof triggers semi-transparency (0.35).
##    - NPC inside building triggers semi-transparency (0.35).
##    - Player inside building triggers full transparency (0.0).
##    - Roof restores to 1.0 (opaque) once cleared.

func _ready() -> void:
	print("==================================================")
	print("--- BEGIN WAVE 17: AIM BUTTON & NPC OCCLUSION TESTS ---")
	print("==================================================")

	test_aim_button_requirement()
	test_npc_building_occlusion_and_ysort()

	print("==================================================")
	print(">>> ALL WAVE 17 TESTS PASSED SUCCESSFULLY! (Code 0) <<<")
	print("==================================================")
	get_tree().quit(0)

func test_aim_button_requirement() -> void:
	print("\n[TEST 1] Testing Aim Button & Laser Behavior...")
	var player_sc := load("res://character/player/player.tscn") as PackedScene
	var player = player_sc.instantiate()
	add_child(player)

	var indicator = player.get("aim_indicator") as AimIndicator
	assert(indicator != null, "Player must possess AimIndicator component")

	# Initial state: unarmed or melee
	assert(player.is_aiming == false, "Player must NOT be aiming initially")
	assert(indicator.is_active == false, "AimIndicator must NOT be active when not aiming")

	# Equip a rifle (M4 Carbine id 175)
	var m4: Item = ItemCreator.create_item_from_id(175)
	assert(m4 is RangedWeapon, "Item 175 must be RangedWeapon")
	player.inventory.put_to_inventory(m4, false)
	player.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)

	# Even with firearm equipped, if "aim" button is NOT pressed, player MUST NOT be aiming!
	Input.action_release("aim")
	player._physics_process(0.016)
	indicator._process(0.016)

	assert(player.is_aiming == false, "Equipping a firearm must NOT automatically enable is_aiming without aim button!")
	assert(player.aim_focus == 0.0, "Aim focus must be 0 when not pressing aim")
	assert(indicator.is_active == false, "Aim indicator laser must NOT be active when not pressing aim button!")

	# Player can move at full speed and sprint when not aiming
	Input.action_press("move_right")
	player.status.stamina = 100.0
	Input.action_press("sprint")
	player._physics_process(0.016)
	assert(player.is_sprinting == true, "Player can sprint with firearm when not aiming")
	Input.action_release("sprint")
	Input.action_release("move_right")

	# Now press the Aim button
	Input.action_press("aim")
	player._physics_process(0.016)
	indicator._process(0.016)

	assert(player.is_aiming == true, "Player.is_aiming must become true when holding aim button!")
	assert(indicator.is_active == true, "Aim indicator laser must become active when holding aim button!")
	assert(not player.is_sprinting, "Player cannot sprint while actively aiming")

	# Accumulate aim focus while stationary
	player.velocity = Vector2.ZERO
	for i in range(120):
		player._physics_process(0.016)
		indicator._process(0.016)

	assert(player.aim_focus > 0.5, "Aim focus must accumulate over time while aiming (got %f)" % player.aim_focus)

	# Release the Aim button
	Input.action_release("aim")
	player._physics_process(0.016)
	indicator._process(0.016)

	assert(player.is_aiming == false, "Releasing aim button must reset is_aiming to false")
	assert(player.aim_focus == 0.0, "Releasing aim button must reset aim_focus to 0.0")
	assert(indicator.is_active == false, "Aim indicator laser must be deactivated on releasing aim button")

	player.queue_free()
	print("  [PASS] Aim button mechanics, laser visibility, and focus reset verified!")

func test_npc_building_occlusion_and_ysort() -> void:
	print("\n[TEST 2] Testing NPC Building Occlusion & Y-Sort Hierarchy...")

	# 1. Verify AISpawner has y_sort_enabled
	var game_world_sc := load("res://scenes/world/game_world.tscn") as PackedScene
	var game_world = game_world_sc.instantiate()
	var spawner = game_world.get_node("Entities/AISpawner")
	assert(spawner != null, "AISpawner node must exist in game world")
	assert(spawner.y_sort_enabled == true, "AISpawner must have y_sort_enabled = true!")

	var entities_node = game_world.get_node("Entities")
	assert(entities_node.y_sort_enabled == true, "Entities node must have y_sort_enabled = true!")
	game_world.queue_free()

	# 2. Verify LocationTemplate has y_sort_enabled
	var loc_temp_sc := load("res://environment/location_template/location_template.tscn") as PackedScene
	var loc_temp = loc_temp_sc.instantiate() as LocationTemplate
	assert(loc_temp.y_sort_enabled == true, "LocationTemplate must have y_sort_enabled = true!")
	var slots_node = loc_temp.get_node("Slots")
	assert(slots_node.y_sort_enabled == true, "LocationTemplate/Slots must have y_sort_enabled = true!")
	loc_temp.queue_free()

	# 3. Test Building roof transparency for NPCs
	var house_sc := load("res://environment/building/village_brown.tscn") as PackedScene
	var house = house_sc.instantiate() as Building
	add_child(house)
	house.global_position = Vector2(1000, 1000)

	var outside = house.get_node("%Outside") as Sprite2D
	assert(outside.self_modulate.a == 1.0, "Building roof must start fully opaque (1.0)")

	# Spawn Zombie NPC
	var zombie_sc := load("res://scenes/ai/zombie.tscn") as PackedScene
	var zombie = zombie_sc.instantiate() as ZombieAI
	add_child(zombie)
	zombie.global_position = house.global_position + Vector2(0, 100) # In front of building (South)

	# Verify Zombie Y-sort setting
	assert(zombie.y_sort_enabled == true, "Zombie must have y_sort_enabled = true!")

	# Simulate Zombie walking behind roof
	house._on_behind_entered(zombie)
	assert(outside.self_modulate.a > 0.30 and outside.self_modulate.a < 0.40, 
		"Roof must become semi-transparent (~0.35) when NPC is behind roof! Got: %f" % outside.self_modulate.a)
	print("  [PASS] Roof became semi-transparent (0.35) when zombie is behind building!")

	# Zombie exits behind roof
	house._on_behind_exited(zombie)
	assert(outside.self_modulate.a == 1.0, "Roof must return to fully opaque (1.0) when zombie leaves")
	print("  [PASS] Roof restored to opaque (1.0) after zombie moved away!")

	# Simulate Zombie entering building interior
	house._on_interior_entered(zombie)
	assert(outside.self_modulate.a > 0.30 and outside.self_modulate.a < 0.40,
		"Roof must become semi-transparent when zombie is inside and player is outside! Got: %f" % outside.self_modulate.a)
	print("  [PASS] Roof became semi-transparent (0.35) when zombie is inside building!")

	# Player enters building while zombie is also inside
	var player_sc := load("res://character/player/player.tscn") as PackedScene
	var player = player_sc.instantiate()
	add_child(player)
	house._on_interior_entered(player)
	assert(outside.self_modulate.a == 0.0, "Roof must become fully transparent (0.0) when player is inside building!")
	print("  [PASS] Roof became fully transparent (0.0) when player entered building!")

	# Player exits building
	house._on_interior_exited(player)
	assert(outside.self_modulate.a > 0.30 and outside.self_modulate.a < 0.40,
		"Roof must return to semi-transparent (0.35) because zombie is still inside!")

	# Zombie exits building
	house._on_interior_exited(zombie)
	assert(outside.self_modulate.a == 1.0, "Roof must return to fully opaque (1.0) when all entities exit")
	print("  [PASS] Roof restored to 1.0 when all entities exited building!")

	house.queue_free()
	zombie.queue_free()
	player.queue_free()
	print("  [PASS] All NPC occlusion & Y-Sort test checks passed!")
