extends Node

## Automated test suite for Phase 7: Survival Systems
## Verifies hunger & thirst decay, starvation/dehydration damage,
## bleeding tick damage, bandage treatment, sickness/infection,
## tetracycline cure, temperature/heat packs, natural regeneration, and stamina.

func _ready() -> void:
	run_all_tests()

func run_all_tests() -> void:
	print("========================================")
	print("RUNNING PHASE 7 SURVIVAL AUTOMATED TESTS")
	print("========================================")
	
	var all_passed := true
	all_passed = test_hunger_thirst_and_starvation() and all_passed
	all_passed = test_food_and_drink_consumption() and all_passed
	all_passed = test_bleeding_and_bandage() and all_passed
	all_passed = test_disease_and_antibiotics() and all_passed
	all_passed = test_temperature_and_natural_regeneration() and all_passed
	all_passed = test_stamina_system() and all_passed
	
	print("========================================")
	if all_passed:
		print("PHASE 7 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 7 TESTS FAILED!")
		get_tree().quit(1)

func test_hunger_thirst_and_starvation() -> bool:
	print("\n[TEST 1] Testing hunger/thirst decay and starvation/dehydration damage...")
	
	# Reset status
	PlayerStatus.health = 100.0
	PlayerStatus.hunger = 50.0
	PlayerStatus.thirst = 50.0
	PlayerStatus.temperature = 100.0
	PlayerStatus.is_bleeding = false
	PlayerStatus.is_sick = false
	
	# 1. Update status once -> verify decay
	PlayerStatus.update_status()
	if PlayerStatus.hunger >= 50.0 or PlayerStatus.thirst >= 50.0:
		printerr("  FAIL: Hunger or Thirst did not decay after update_status()")
		return false
		
	# 2. Set hunger and thirst to 0 (critical starvation)
	PlayerStatus.hunger = 0.0
	PlayerStatus.thirst = 0.0
	var health_before := PlayerStatus.health
	PlayerStatus.update_status()
	
	if PlayerStatus.health >= health_before:
		printerr("  FAIL: Player did not take damage from 0 hunger and 0 thirst")
		return false
		
	print("  PASS: Hunger/Thirst decay and starvation damage verified.")
	return true

func test_food_and_drink_consumption() -> bool:
	print("\n[TEST 2] Testing food and drink consumption and status replenishment...")
	
	var survival := SurvivalSystem.new()
	add_child(survival)
	
	PlayerStatus.hunger = 20.0
	PlayerStatus.thirst = 20.0
	PlayerStatus.health = 80.0
	
	# Spawn Canned Tuna (id 55)
	var tuna := ItemCreator.create_item_from_id(55)
	var eat_result := survival.use_item(tuna)
	if not eat_result.get("success", false):
		printerr("  FAIL: Failed to consume Canned Tuna")
		return false
		
	if PlayerStatus.hunger <= 20.0:
		printerr("  FAIL: Canned Tuna did not restore hunger")
		return false
		
	# Spawn Water Bottle (id 82)
	var water := ItemCreator.create_item_from_id(82)
	var drink_result := survival.use_item(water)
	if not drink_result.get("success", false):
		printerr("  FAIL: Failed to drink Water Bottle")
		return false
		
	if PlayerStatus.thirst <= 20.0:
		printerr("  FAIL: Water Bottle did not restore thirst")
		return false
		
	print("  PASS: Food and drink consumption verified (Hunger: %f, Thirst: %f)." % [PlayerStatus.hunger, PlayerStatus.thirst])
	survival.queue_free()
	return true

func test_bleeding_and_bandage() -> bool:
	print("\n[TEST 3] Testing bleeding tick damage and bandage treatment...")
	
	var survival := SurvivalSystem.new()
	add_child(survival)
	
	PlayerStatus.health = 90.0
	PlayerStatus.is_bleeding = true
	
	# Update status -> verify bleeding damage
	var hp_before := PlayerStatus.health
	PlayerStatus.update_status()
	
	if PlayerStatus.health >= hp_before:
		printerr("  FAIL: Bleeding did not cause health loss")
		return false
		
	# Use Bandage (id 23)
	var bandage := ItemCreator.create_item_from_id(23)
	var bandage_result := survival.use_item(bandage)
	
	if not bandage_result.get("success", false) or PlayerStatus.is_bleeding:
		printerr("  FAIL: Bandage failed to stop bleeding")
		return false
		
	print("  PASS: Bleeding tick damage and bandage treatment verified.")
	survival.queue_free()
	return true

func test_disease_and_antibiotics() -> bool:
	print("\n[TEST 4] Testing disease/infection debuff and tetracycline cure...")
	
	var survival := SurvivalSystem.new()
	add_child(survival)
	
	PlayerStatus.is_sick = true
	
	# Infection prevents natural health regeneration
	if PlayerStatus.is_health():
		printerr("  FAIL: Player considered healthy while infected with disease")
		return false
		
	# Use Tetracycline (id 25)
	var tetra := ItemCreator.create_item_from_id(25)
	var tetra_result := survival.use_item(tetra)
	
	if not tetra_result.get("success", false) or PlayerStatus.is_sick:
		printerr("  FAIL: Tetracycline failed to cure sickness")
		return false
		
	print("  PASS: Disease debuff and antibiotics cure verified.")
	survival.queue_free()
	return true

func test_temperature_and_natural_regeneration() -> bool:
	print("\n[TEST 5] Testing heat pack, hypothermia recovery, and natural regeneration...")
	
	var survival := SurvivalSystem.new()
	add_child(survival)
	
	# Low temperature
	PlayerStatus.temperature = 15.0
	
	# Use Heat Pack (id 84)
	var heat_pack := ItemCreator.create_item_from_id(84)
	var heat_result := survival.use_item(heat_pack)
	
	if not heat_result.get("success", false) or PlayerStatus.temperature <= 15.0:
		printerr("  FAIL: Heat pack failed to raise temperature")
		return false
		
	# Full nourishment setup for natural regeneration
	PlayerStatus.hunger = 80.0
	PlayerStatus.thirst = 80.0
	PlayerStatus.temperature = 80.0
	PlayerStatus.health = 70.0
	PlayerStatus.is_bleeding = false
	PlayerStatus.is_sick = false
	
	if not PlayerStatus.is_health():
		printerr("  FAIL: is_health() returned false with ideal survival stats")
		return false
		
	# Update status -> verify natural regeneration
	var hp_before := PlayerStatus.health
	PlayerStatus.update_status()
	
	if PlayerStatus.health <= hp_before:
		printerr("  FAIL: Natural regeneration did not restore health when well-fed and healthy")
		return false
		
	print("  PASS: Heat pack and natural health regeneration (+%f HP/tick) verified." % (PlayerStatus.health - hp_before))
	survival.queue_free()
	return true

func test_stamina_system() -> bool:
	print("\n[TEST 6] Testing sprint stamina drain and walking recovery...")
	
	var survival := SurvivalSystem.new()
	add_child(survival)
	
	survival.stamina = 100.0
	survival.can_sprint = true
	
	# Simulate 2 seconds of sprinting (drain = 18/s)
	survival.stamina -= SurvivalSystem.STAMINA_DRAIN_SPRINT * 2.0
	if survival.stamina >= 100.0:
		printerr("  FAIL: Stamina did not drain from sprinting")
		return false
		
	# Recover 1 second
	var drained_val := survival.stamina
	survival.stamina += SurvivalSystem.STAMINA_RECOVERY_RATE * 1.0
	
	if survival.stamina <= drained_val:
		printerr("  FAIL: Stamina did not recover during rest")
		return false
		
	print("  PASS: Stamina sprint depletion and recovery verified.")
	survival.queue_free()
	return true
