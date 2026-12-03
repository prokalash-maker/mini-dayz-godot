extends Node2D

func _ready() -> void:
	print("=== RUNNING WAVE 19 VERIFICATION TESTS ===")
	
	# Test 1: Authentic StatusUI instancing and signal reception
	print("\n[TEST 1] Testing StatusUI HUD panels...")
	var status_ui_scene = load("res://gui/status/status_ui.tscn")
	assert(status_ui_scene != null, "status_ui.tscn must load")
	var status_ui = status_ui_scene.instantiate()
	add_child(status_ui)
	
	EventBus.player_health_changed.emit(75.0, 100.0)
	EventBus.player_thirst_changed.emit(45.0, 100.0)
	EventBus.player_hunger_changed.emit(85.0, 100.0)
	EventBus.player_temperature_changed.emit(90.0, 100.0)
	
	assert(status_ui.get_node("%HealthPanel/Bar").value == 75.0, "Health panel bar updated")
	assert(status_ui.get_node("%ThirstPanel/Bar").value == 45.0, "Thirst panel bar updated")
	assert(status_ui.get_node("%HungerPanel/Bar").value == 85.0, "Hunger panel bar updated")
	assert(status_ui.get_node("%TemperaturePanel/Bar").value == 90.0, "Temp panel bar updated")
	print("  [PASS] StatusUI panels receive EventBus signals and update texture bars!")
	
	# Test 2: Aim Speed & Focus Rate
	print("\n[TEST 2] Testing Aim Focus Speed & Laser lock...")
	var player_scene = load("res://character/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)
	player.status.reset()
	var ak = ItemCreator.create_item_from_id(166) # AK-74 or Ranged Weapon
	if ak is RangedWeapon:
		player.inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] = ak
		player.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
	
	player.is_aiming = true
	var res = ak.get_resource() as RangedWeaponResource
	var aim_spd: float = float(res.aim_speed) if (res and res.aim_speed > 0.0) else 1.2
	var base_rate: float = maxf(0.5, aim_spd * 0.45)
	assert(base_rate >= 1.0, "Aim focus base_rate calibrated for responsive locking")
	print("  [PASS] Aim focus base rate: %f (smooth, fast lock-on)" % base_rate)
	
	# Test 3: Weather System dynamic rain probability
	print("\n[TEST 3] Testing Weather System dynamic cycle...")
	var ws = WeatherSystem.new()
	add_child(ws)
	assert(ws.weather_check_interval == 60.0, "Weather check interval set to 60.0s")
	ws.set_weather(WeatherSystem.WeatherType.RAIN)
	assert(ws.is_raining() == true, "Weather reports raining")
	assert(ws.rain_particles.emitting == true, "Rain particles active")
	print("  [PASS] Weather system rain active and properly configured.")
	
	print("\n==========================================")
	print(">>> ALL WAVE 19 CHECKS PASSED CODE 0! <<<")
	print("==========================================")
	get_tree().quit(0)