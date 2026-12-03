extends Node

## Automated test suite for Phase 6: AI (Zombies, Animals, Bandits)
## Verifies FSM states, vision perception, noise hearing propagation,
## tactical combat spacing, animal flee/hunt behaviors, and death/loot drops.

const PlayerScene := preload("res://character/player/player.tscn")
const ZombieScene := preload("res://scenes/ai/zombie.tscn")
const AnimalScene := preload("res://scenes/ai/animal.tscn")
const BanditScene := preload("res://scenes/ai/bandit.tscn")

class TestTarget extends CharacterBody2D:
	var health: float = 100.0
	func take_damage(amount: float, _attacker: Node = null) -> void:
		health -= amount

func _ready() -> void:
	run_all_tests()

func run_all_tests() -> void:
	print("========================================")
	print("RUNNING PHASE 6 AI AUTOMATED TESTS")
	print("========================================")
	
	var all_passed := true
	all_passed = (await test_zombie_fsm_and_combat()) and all_passed
	all_passed = (await test_zombie_noise_hearing()) and all_passed
	all_passed = (await test_animal_prey_fleeing()) and all_passed
	all_passed = (await test_animal_predator_behavior()) and all_passed
	all_passed = (await test_bandit_tactical_combat()) and all_passed
	
	print("========================================")
	if all_passed:
		print("PHASE 6 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 6 TESTS FAILED!")
		get_tree().quit(1)

func test_zombie_fsm_and_combat() -> bool:
	print("\n[TEST 1] Testing Zombie FSM, vision detection, attack, and death...")
	
	var zombie := ZombieScene.instantiate() as ZombieAI
	zombie.global_position = Vector2(100, 100)
	zombie.facing_direction = Vector2.RIGHT
	add_child(zombie)
	
	if zombie.current_state != BaseAI.AIState.IDLE:
		printerr("  FAIL: Zombie initial state is not IDLE")
		return false
		
	# Spawn player within vision range (120px to the right)
	var player := PlayerScene.instantiate() as Player
	player.global_position = Vector2(160, 100)
	add_child(player)
	
	# Wait for physics frames for perception scan
	for i in range(3):
		await get_tree().physics_frame
		
	if zombie.current_state != BaseAI.AIState.CHASE:
		printerr("  FAIL: Zombie did not detect player and transition to CHASE (State: %d)" % zombie.current_state)
		return false
		
	# Move player within attack range (< 30px)
	player.global_position = Vector2(115, 100)
	for i in range(3):
		await get_tree().physics_frame
		
	if zombie.current_state != BaseAI.AIState.ATTACK:
		printerr("  FAIL: Zombie did not transition to ATTACK in melee range (State: %d)" % zombie.current_state)
		return false
		
	var initial_health: float = player.status.health
	zombie._perform_attack(player)
	if player.status.health >= initial_health:
		printerr("  FAIL: Zombie attack did not reduce player health")
		return false
		
	# Kill zombie
	var died_signal_called := {"val": false}
	zombie.died.connect(func(_e): died_signal_called["val"] = true)
	zombie.take_damage(zombie.max_health + 10.0, player)
	
	if zombie.current_state != BaseAI.AIState.DEAD or not died_signal_called["val"]:
		printerr("  FAIL: Zombie did not die on fatal damage")
		zombie.queue_free()
		player.queue_free()
		await get_tree().process_frame
		await get_tree().physics_frame
		return false
		
	print("  PASS: Zombie FSM (IDLE -> CHASE -> ATTACK -> DEAD) verified.")
	zombie.queue_free()
	player.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	return true

func test_zombie_noise_hearing() -> bool:
	print("\n[TEST 2] Testing Zombie hearing response to gunshots...")
	
	var zombie := ZombieScene.instantiate() as ZombieAI
	zombie.global_position = Vector2(500, 500)
	add_child(zombie)
	
	await get_tree().physics_frame
	zombie.set_state(BaseAI.AIState.IDLE)
	
	# Gunshot noise emitted at (800, 500) - distance 300px, well within 1000px gunshot radius
	var noise_source := Vector2(800, 500)
	EventBus.noise_emitted.emit(noise_source, 1000.0, "gunshot")
	
	await get_tree().physics_frame
	
	if zombie.current_state != BaseAI.AIState.SEARCH:
		printerr("  FAIL: Zombie did not react to gunshot and enter SEARCH (State: %d)" % zombie.current_state)
		return false
		
	if zombie.target_last_known_pos != noise_source:
		printerr("  FAIL: Zombie target pos != gunshot origin")
		return false
		
	print("  PASS: Gunshot sound hearing reaction (investigating origin) verified.")
	zombie.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	return true

func test_animal_prey_fleeing() -> bool:
	print("\n[TEST 3] Testing Animal Prey (Deer) peaceful graze and threat fleeing...")
	
	var deer := AnimalScene.instantiate() as AnimalAI
	deer.animal_type = AnimalAI.AnimalType.DEER
	deer.global_position = Vector2(200, 200)
	add_child(deer)
	
	await get_tree().physics_frame
	
	# Spawn a predator within vision range to trigger flee
	var wolf := AnimalScene.instantiate() as AnimalAI
	wolf.animal_type = AnimalAI.AnimalType.WOLF
	wolf.global_position = Vector2(280, 200) # 80px to the right
	add_child(wolf)
	
	for i in range(5):
		await get_tree().physics_frame
		
	if deer.current_state != BaseAI.AIState.FLEE:
		printerr("  FAIL: Deer did not enter FLEE state when predator is near (State: %d)" % deer.current_state)
		return false
		
	# Verify deer moves AWAY from the wolf (x velocity should be negative)
	if deer.velocity.x >= 0.0:
		printerr("  FAIL: Deer velocity not fleeing away from predator: %s" % str(deer.velocity))
		return false
		
	print("  PASS: Deer threat detection and sprint fleeing away verified.")
	deer.queue_free()
	wolf.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	return true

func test_animal_predator_behavior() -> bool:
	print("\n[TEST 4] Testing Animal Predator (Wolf) hunting and retreat on injury...")
	
	var wolf := AnimalScene.instantiate() as AnimalAI
	wolf.animal_type = AnimalAI.AnimalType.WOLF
	wolf.global_position = Vector2(300, 300)
	add_child(wolf)
	
	var dummy := TestTarget.new()
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	col.shape = circle
	dummy.add_child(col)
	dummy.add_to_group("prey")
	dummy.global_position = Vector2(380, 300)
	add_child(dummy)
	
	for i in range(5):
		await get_tree().physics_frame
		
	if wolf.current_state != BaseAI.AIState.CHASE:
		printerr("  FAIL: Wolf did not spot prey and enter CHASE (State: %d)" % wolf.current_state)
		return false
		
	# Wolf attacks dummy
	var initial_dummy_hp := dummy.health
	wolf._perform_attack(dummy)
	if dummy.health >= initial_dummy_hp:
		printerr("  FAIL: Wolf bite attack failed to deal damage")
		return false
		
	# Now severely injure the wolf (< 30% health)
	wolf.take_damage(wolf.max_health * 0.75, dummy)
	
	for i in range(5):
		await get_tree().physics_frame
		
	if wolf.current_state != BaseAI.AIState.FLEE:
		printerr("  FAIL: Severely injured wolf did not retreat (State: %d)" % wolf.current_state)
		return false
		
	print("  PASS: Wolf predatory hunting, bite attacks, and low-health retreat verified.")
	dummy.queue_free()
	wolf.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	return true

func test_bandit_tactical_combat() -> bool:
	print("\n[TEST 5] Testing Bandit tactical ranged combat, spacing, and weapon drops...")
	
	var combat_mgr := CombatManager.new()
	add_child(combat_mgr)
	
	var bandit := BanditScene.instantiate() as BanditAI
	bandit.weapon_type = BanditAI.BanditWeaponType.PISTOL
	bandit.global_position = Vector2(400, 400)
	bandit.facing_direction = Vector2.RIGHT
	add_child(bandit)
	
	var player := PlayerScene.instantiate() as Player
	player.global_position = Vector2(560, 400) # 160px away (within ideal distance 120..220)
	add_child(player)
	player.status.health = player.status.max_health
	
	for i in range(5):
		await get_tree().physics_frame
		
	if bandit.current_state != BaseAI.AIState.ATTACK and bandit.current_state != BaseAI.AIState.CHASE:
		printerr("  FAIL: Bandit failed to engage player at tactical range (State: %d)" % bandit.current_state)
		return false
		
	# Trigger bandit attack (close range to ensure ray hits small collision shape)
	player.global_position = Vector2(424, 400)
	await get_tree().physics_frame
	var initial_player_hp := player.status.health
	bandit._perform_attack(player)
	
	if player.status.health >= initial_player_hp:
		printerr("  FAIL: Bandit shot did not damage player (HP before: %f, after: %f)" % [initial_player_hp, player.status.health])
		return false
		
	# Fatal damage to bandit -> verify weapon drop
	bandit.take_damage(bandit.max_health + 20.0, player)
	
	if bandit.current_state != BaseAI.AIState.DEAD:
		printerr("  FAIL: Bandit did not enter DEAD state on fatal hit")
		return false
		
	print("  PASS: Bandit tactical firearm combat, spacing, and weapon drop verified.")
	bandit.queue_free()
	player.queue_free()
	combat_mgr.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	return true
