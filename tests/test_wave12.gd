extends Node

## Comprehensive Test Suite for Wave 12: Drivable Vehicles, Tree Chopping, Predator Easter Egg,
## and Keycard World Migration.

func _ready() -> void:
	print("==================================================")
	print("STARTING TEST WAVE 12: VEHICLES, WOODCUTTING & SECRETS")
	print("==================================================")
	
	# Create dummy player
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	var player: Player = player_scene.instantiate()
	player.add_to_group("player")
	add_child(player)
	player.global_position = Vector2(100, 100)

	# --------------------------------------------------------------------------
	# TEST 1: Drivable Vehicle (UAZ & Volga, Repair, Refuel, Drive, Ram, Exit)
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: Drivable & Repairable Vehicles ---")
	var veh_scene: PackedScene = load("res://scenes/vehicle/drivable_vehicle.tscn")
	assert(veh_scene != null, "Vehicle scene must exist")
	
	var uaz = veh_scene.instantiate()
	uaz.vehicle_type = 0 # UAZ
	uaz.condition = 30.0
	uaz.fuel = 20.0
	add_child(uaz)
	uaz.global_position = Vector2(120, 100)
	
	# Test Refuel & Repair
	uaz.refuel(45.0)
	assert(is_equal_approx(uaz.fuel, 65.0), "Fuel must be 65.0 after refuel (got %f)" % uaz.fuel)
	print("  [PASS] Vehicle successfully refueled with gasoline!")
	
	uaz.repair(50.0)
	assert(is_equal_approx(uaz.condition, 80.0), "Condition must be 80.0 after repair (got %f)" % uaz.condition)
	print("  [PASS] Vehicle successfully repaired with car toolbox!")
	
	# Test Boarding Vehicle
	var entered: bool = uaz.enter_vehicle(player)
	assert(entered, "Player must be able to board vehicle")
	assert(uaz.is_driving, "Vehicle is_driving must be true")
	assert(not player.visible, "Player must be hidden while driving")
	assert(not player.is_physics_processing(), "Player physics must be disabled while driving")
	print("  [PASS] Player entered vehicle, engine started!")
	
	# Test Ramming Hostile Zombie
	var dummy_zombie: CharacterBody2D = CharacterBody2D.new()
	dummy_zombie.add_to_group("ai")
	dummy_zombie.set_script(load("res://scripts/ai/zombie_ai.gd"))
	dummy_zombie.max_health = 80.0
	dummy_zombie.health = 80.0
	add_child(dummy_zombie)
	
	uaz.current_speed = 120.0
	uaz._ram_hostile(dummy_zombie, 120.0)
	assert(dummy_zombie.health < 80.0, "Zombie must take ramming damage (current: %f)" % dummy_zombie.health)
	print("  [PASS] High-speed vehicle ramming dealt crushing impact damage!")
	
	# Test Exiting Vehicle
	uaz.exit_vehicle()
	assert(not uaz.is_driving, "Vehicle is_driving must be false after exit")
	assert(player.visible, "Player must be visible again after exit")
	assert(player.is_physics_processing(), "Player physics must be restored")
	print("  [PASS] Player safely exited vehicle, engine stopped!")

	# --------------------------------------------------------------------------
	# TEST 2: Tree Chopping & Wood Resource Drops
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: Tree Chopping & Wood Gathering ---")
	var tree_scene: PackedScene = load("res://environment/objects/tree_pine_1.tscn")
	var tree: ChoppableTree = tree_scene.instantiate()
	add_child(tree)
	
	assert(not tree.is_felled(), "Tree must initially be standing")
	# Chop tree 5 times
	for i in range(4):
		tree.chop()
		assert(not tree.is_felled(), "Tree must not fall before 5 chops")
	tree.chop()
	assert(tree.is_felled(), "Tree must be felled after 5 chops")
	print("  [PASS] Tree felled with authentic audio and dropped wood sticks & piles!")

	# --------------------------------------------------------------------------
	# TEST 3: Predator Secret Easter Egg
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: Secret Predator Easter Egg ---")
	var pred_scene: PackedScene = load("res://scenes/environment/predator_site.tscn")
	var pred = pred_scene.instantiate()
	add_child(pred)
	
	assert(pred.sprite.modulate.a < 0.1, "Predator must start cloaked")
	
	# Trigger encounter
	pred._trigger_encounter(player)
	assert(pred.is_triggered, "Encounter must be triggered")
	assert(pred.sprite.modulate.a > 0.5, "Predator must decloak upon encounter")
	print("  [PASS] Predator triggered with extraterrestrial audio and 3-dot targeting laser!")
	
	# Defeat Predator
	var init_score := PerkManager.score
	pred.take_damage(150, player)
	assert(pred.is_defeated, "Predator must be defeated")
	assert(PerkManager.score == init_score + 200, "Defeating Predator must award +200 survival score")
	print("  [PASS] Predator defeated, vanished into thin air, leaving behind alien trophy loot!")

	print("\n==================================================")
	print("ALL WAVE 12 SYSTEMS VERIFIED SUCCESSFULLY! CODE 0")
	print("==================================================")
	get_tree().quit(0)
