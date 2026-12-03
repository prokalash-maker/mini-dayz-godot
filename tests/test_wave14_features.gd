extends Node2D

func _ready() -> void:
	print("\n==================================================")
	print("STARTING TEST: WAVE 14 (WEATHER, MINI DAYZ AIMING, VITALS & HUD)")
	print("==================================================\n")

	# Setup minimal player
	var player_scene := load("res://character/player/player.tscn") as PackedScene
	var player := player_scene.instantiate() as CharacterBody2D
	add_child(player)
	player.global_position = Vector2(500, 500)

	# --- TEST 1: WEATHER SYSTEM & RAIN TRACKING ---
	print("--- TEST 1: Weather System & Rain Effects ---")
	var weather_sys := WeatherSystem.new()
	add_child(weather_sys)
	weather_sys.player_ref = player
	weather_sys.set_weather(WeatherSystem.WeatherType.RAIN)
	
	assert(weather_sys.is_raining() == true, "Weather should report raining")
	assert(weather_sys.rain_particles.emitting == true, "Rain particles should emit when raining")
	
	# Simulate 1 frame to ensure position follows player
	weather_sys._process(0.1)
	assert(weather_sys.rain_particles.global_position == player.global_position, "Rain particles must follow player position")
	
	var initial_temp: float = player.status.temperature
	player.is_sheltered = false
	weather_sys._process(1.0)
	assert(player.status.temperature < initial_temp, "Unsheltered player in rain must experience temperature drop")
	print("  [PASS] WeatherSystem rain emission, tracking, and cooling verified.")

	# --- TEST 2: AUTHENTIC MINI DAYZ AIMING ---
	print("\n--- TEST 2: Mini DayZ Aiming & Focus Stages ---")
	# Equip a firearm (ID 191 Kolt 1911)
	var kolt_res := load("res://item/res/ranged_weapon/kolt_1911.tres") as RangedWeaponResource
	assert(kolt_res != null, "Kolt 1911 resource must exist")
	
	var kolt := Pistol.new()
	kolt.resource = kolt_res
	kolt.round = NumberItem.new()
	kolt.round.number = 7
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL] = kolt
	player.weapon_state = PlayerStateMachine.WeaponState.PISTOL

	# Without pressing aim button, indicator must remain inactive
	assert(player.aim_indicator != null, "Aim indicator must be present on player")
	Input.action_release("aim")
	player._physics_process(0.016)
	player.aim_indicator._process(0.016)
	assert(player.aim_indicator.is_active == false, "Aim indicator must NOT be active without aim button pressed")

	# Press aim button: indicator activates
	Input.action_press("aim")
	player._physics_process(0.016)
	player.aim_indicator._process(0.016)
	assert(player.aim_indicator.is_active == true, "Aim indicator must be active when holding aim button")

	# Test stationary focus buildup: Red -> Yellow -> Green
	player.velocity = Vector2.ZERO
	player.aim_focus = 0.0
	assert(player.aim_focus < 0.40, "Initial aim should be under 0.40 (RED)")

	# Simulate 1.5 seconds stationary
	for i in range(90):
		player._physics_process(0.016)
	
	assert(player.aim_focus >= 0.85, "Standing still must focus aim to >= 0.85 (GREEN LASER)")
	player.aim_indicator._process(0.016)
	print("  [PASS] Stationary aim successfully settled to GREEN LASER (Focus: %0.2f)" % player.aim_focus)

	# Moving kicks focus down
	player.velocity = Vector2(100, 0)
	for i in range(30):
		player._physics_process(0.016)
	assert(player.aim_focus < 0.85, "Moving must kick aim focus down below Green")
	print("  [PASS] Movement kicked aim dispersion open (Focus dropped to: %0.2f)" % player.aim_focus)
	Input.action_release("aim")

	# --- TEST 3: VITALS (STAMINA, SHIVERING, COUGH, BLEEDING) ---
	print("\n--- TEST 3: Vitals Mechanics (Stamina, Freezing, Cough, Bleed) ---")
	# 3A: Stamina
	var start_stamina: float = player.status.stamina
	assert(start_stamina == 100.0, "Stamina should start at 100")
	player.status.stamina -= 25.0
	assert(player.status.stamina == 75.0, "Stamina decrease verified")
	
	# 3B: Temperature & Shivering Debuff (< 25)
	player.status.temperature = 20.0
	player.status.update_status()
	assert(player.status.is_shivering == true, "Status must report shivering when temp < 25")
	assert(player.status.speed < 95, "Shivering player must experience movement speed penalty")
	print("  [PASS] Freezing temperature triggered shivering state and speed penalty (Speed: %d)" % player.status.speed)

	# 3C: Infection Coughing
	player.status.is_sick = true
	var cough_received := [false]
	player.status.cough_occurred.connect(func(): cough_received[0] = true)
	player.status.trigger_cough()
	assert(cough_received[0] == true, "Sickness must emit cough event")
	print("  [PASS] Infection coughing triggered and emitted sound/alert.")

	# 3D: Bleeding Blood Drops
	player.status.is_bleeding = true
	var child_count_before: int = get_child_count()
	player._spawn_blood_drop()
	assert(get_child_count() > child_count_before, "Bleeding must spawn blood drop on ground")
	print("  [PASS] Bleeding spawned blood drops.")

	# --- TEST 4: HUD & VIGNETTES ---
	print("\n--- TEST 4: HUD Bars & Screen Vignettes ---")
	var hud_scene := load("res://scenes/ui/hud.tscn") as PackedScene
	var hud := hud_scene.instantiate() as HUD
	add_child(hud)
	assert(hud.stamina_bar != null, "HUD must have StaminaBar")
	assert(hud.blood_vignette != null, "HUD must have BloodVignette")
	assert(hud.frost_vignette != null, "HUD must have FrostVignette")
	assert(hud.toxic_vignette != null, "HUD must have ToxicVignette")

	hud._on_stamina_changed(65.0, 100.0)
	assert(hud.stamina_bar.value == 65.0, "HUD StaminaBar value updated correctly")
	print("  [PASS] HUD Vitals and Screen Vignettes initialized and verified.")

	print("\n==================================================")
	print("ALL WAVE 14 VERIFICATIONS PASSED! CODE 0")
	print("==================================================")
	get_tree().quit(0)
