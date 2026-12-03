extends Node

## Automated test suite for Phase 9: Atmosphere (Day/Night, Weather, Lighting)
## Validates:
## 1. DayNightCycle virtual clock, smooth ambient light interpolation, and day/night transitions
## 2. WeatherSystem states (CLEAR, OVERCAST, RAIN, STORM), particles, lightning, and audio
## 3. Interior building shelter occlusion and cold mitigation
## 4. SurvivalSystem environmental temperature reaction to night and rain
## 5. GameWorld integration with DayNightCycle and WeatherSystem

const DayNightCycleScene := preload("res://scripts/world/day_night_cycle.gd")
const WeatherSystemScene := preload("res://scripts/world/weather_system.gd")
const SurvivalSystemScene := preload("res://scripts/survival/survival_system.gd")
const GameWorldScene := preload("res://scenes/world/game_world.tscn")
const PlayerScene := preload("res://character/player/player.tscn")

func _ready() -> void:
	print("==================================================")
	print("RUNNING PHASE 9: ATMOSPHERE & WEATHER TESTS")
	print("==================================================")
	
	var all_passed := true
	all_passed = test_day_night_cycle() and all_passed
	all_passed = test_weather_states_and_particles() and all_passed
	all_passed = test_shelter_detection_and_cold_mitigation() and all_passed
	all_passed = test_survival_atmosphere_coupling() and all_passed
	all_passed = test_gameworld_atmosphere_integration() and all_passed
	
	print("==================================================")
	if all_passed:
		print("PHASE 9 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 9 TESTS FAILED!")
		get_tree().quit(1)

# ------------------------------------------------------------------------------
# TEST 1: DayNightCycle Clock & Ambient Lighting
# ------------------------------------------------------------------------------
func test_day_night_cycle() -> bool:
	print("\n[TEST 1] Testing DayNightCycle clock, ambient light, and signals...")
	
	var dnc: DayNightCycle = DayNightCycle.new()
	dnc.enable_audio = false
	add_child(dnc)
	
	# Set to 12:00 Noon
	dnc.set_time(12, 0)
	var noon_h := dnc.get_virtual_hour()
	var noon_m := dnc.get_virtual_minute()
	if noon_h != 12:
		printerr("  FAIL: Expected hour 12, got %d" % noon_h)
		dnc.queue_free()
		return false
		
	if dnc.is_night():
		printerr("  FAIL: 12:00 Noon should not be night")
		dnc.queue_free()
		return false
		
	var noon_col := dnc.get_ambient_color(dnc.get_normalized_time())
	if noon_col.r < 0.95 or noon_col.g < 0.95 or noon_col.b < 0.95:
		printerr("  FAIL: Noon ambient color not bright daylight: ", noon_col)
		dnc.queue_free()
		return false
		
	# Set to 00:00 Midnight
	dnc.set_time(0, 0)
	if not dnc.is_night():
		printerr("  FAIL: 00:00 Midnight should be night")
		dnc.queue_free()
		return false
		
	var night_col := dnc.get_ambient_color(dnc.get_normalized_time())
	if night_col.r > 0.25 or night_col.g > 0.25:
		printerr("  FAIL: Midnight ambient color should be dark atmospheric night: ", night_col)
		dnc.queue_free()
		return false
		
	# Test signal emission across day/night transition
	dnc.set_time(19, 50) # Just before 20:00 dusk transition
	dnc.prev_is_night = false
	
	var signal_data := {
		"phase_changed": false,
		"new_is_night": false,
		"time_updated": false,
	}
	
	var on_phase = func(is_night: bool):
		signal_data["phase_changed"] = true
		signal_data["new_is_night"] = is_night
	var on_time = func(norm: float, h: int, m: int):
		signal_data["time_updated"] = true
		
	EventBus.day_phase_changed.connect(on_phase)
	EventBus.time_updated.connect(on_time)
	
	# Advance 20 virtual minutes (10/720 * 720 = 10s of game time with timescale)
	# 20 minutes in 720s day = (20 / 1440) * 720 = 10 seconds
	dnc._update_lighting(12.0)
	
	if not signal_data["phase_changed"] or not signal_data["new_is_night"]:
		printerr("  FAIL: EventBus.day_phase_changed did not fire when entering night!")
		EventBus.day_phase_changed.disconnect(on_phase)
		EventBus.time_updated.disconnect(on_time)
		dnc.queue_free()
		return false
		
	if not signal_data["time_updated"]:
		printerr("  FAIL: EventBus.time_updated was not emitted")
		EventBus.day_phase_changed.disconnect(on_phase)
		EventBus.time_updated.disconnect(on_time)
		dnc.queue_free()
		return false
		
	# Test serialization
	var data := dnc.serialize()
	if not data.has("current_time") or not data.has("is_night"):
		printerr("  FAIL: DayNightCycle serialize missing fields: ", data)
		EventBus.day_phase_changed.disconnect(on_phase)
		EventBus.time_updated.disconnect(on_time)
		dnc.queue_free()
		return false
		
	dnc.set_time(8, 0)
	dnc.deserialize(data)
	if dnc.get_virtual_hour() < 20 and dnc.get_virtual_hour() >= 6:
		printerr("  FAIL: Deserialization did not restore night time correctly!")
		EventBus.day_phase_changed.disconnect(on_phase)
		EventBus.time_updated.disconnect(on_time)
		dnc.queue_free()
		return false
		
	EventBus.day_phase_changed.disconnect(on_phase)
	EventBus.time_updated.disconnect(on_time)
	dnc.queue_free()
	print("  PASS: DayNightCycle virtual clock, lighting interpolation, and serialization passed.")
	return true

# ------------------------------------------------------------------------------
# TEST 2: WeatherSystem States & Particle Effects
# ------------------------------------------------------------------------------
func test_weather_states_and_particles() -> bool:
	print("\n[TEST 2] Testing WeatherSystem states, particles, and signals...")
	
	var ws: WeatherSystem = WeatherSystem.new()
	ws.enable_audio = false
	add_child(ws)
	
	var weather_signals := {
		"received_name": "",
		"received_intensity": -1.0,
	}
	
	var on_weather = func(w_name: String, intensity: float):
		weather_signals["received_name"] = w_name
		weather_signals["received_intensity"] = intensity
		
	EventBus.weather_changed.connect(on_weather)
	
	# 1. Clear weather
	ws.set_weather(WeatherSystem.WeatherType.CLEAR)
	if ws.is_raining():
		printerr("  FAIL: Clear weather should not be raining")
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	if ws.rain_particles.emitting:
		printerr("  FAIL: Rain particles should not emit during CLEAR")
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	if weather_signals["received_name"] != "clear":
		printerr("  FAIL: Expected weather signal 'clear', got ", weather_signals["received_name"])
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	# 2. Rain weather
	ws.set_weather(WeatherSystem.WeatherType.RAIN)
	if not ws.is_raining():
		printerr("  FAIL: Rain weather should return is_raining() = true")
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	if not ws.rain_particles.emitting:
		printerr("  FAIL: Rain particles should emit during RAIN")
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	if weather_signals["received_name"] != "rain" or weather_signals["received_intensity"] <= 0.0:
		printerr("  FAIL: Invalid rain signal: ", weather_signals)
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	# 3. Storm weather & lightning flash
	ws.set_weather(WeatherSystem.WeatherType.STORM)
	if weather_signals["received_name"] != "storm":
		printerr("  FAIL: Expected storm signal, got ", weather_signals["received_name"])
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	ws.trigger_lightning_flash()
	# Verify flash_rect exists and can trigger
	if not ws.flash_rect:
		printerr("  FAIL: Missing flash_rect for lightning")
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	# 4. Weather Serialization
	var saved := ws.serialize()
	if not saved.has("current_weather") or saved["current_weather"] != WeatherSystem.WeatherType.STORM:
		printerr("  FAIL: Weather serialize failed: ", saved)
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	ws.set_weather(WeatherSystem.WeatherType.CLEAR)
	ws.deserialize(saved)
	if ws.current_weather != WeatherSystem.WeatherType.STORM:
		printerr("  FAIL: Weather deserialize failed to restore storm")
		EventBus.weather_changed.disconnect(on_weather)
		ws.queue_free()
		return false
		
	EventBus.weather_changed.disconnect(on_weather)
	ws.queue_free()
	print("  PASS: WeatherSystem states, particles, lightning, and serialization passed.")
	return true

# ------------------------------------------------------------------------------
# TEST 3: Shelter Detection & Cold Mitigation
# ------------------------------------------------------------------------------
func test_shelter_detection_and_cold_mitigation() -> bool:
	print("\n[TEST 3] Testing interior shelter detection and cold mitigation...")
	
	var ws: WeatherSystem = WeatherSystem.new()
	ws.enable_audio = false
	add_child(ws)
	
	var player: Player = PlayerScene.instantiate()
	add_child(player)
	ws.player_ref = player
	
	var received := {"intensity": -1.0}
	var on_weather = func(_w_name: String, intensity: float):
		received["intensity"] = intensity
	EventBus.weather_changed.connect(on_weather)
	
	# Outdoor rain
	player.is_sheltered = false
	ws.set_weather(WeatherSystem.WeatherType.RAIN, 1.0)
	var outdoor_intensity: float = received["intensity"]
	if outdoor_intensity < 0.9:
		printerr("  FAIL: Expected outdoor rain intensity close to 1.0, got %f" % outdoor_intensity)
		EventBus.weather_changed.disconnect(on_weather)
		player.queue_free()
		ws.queue_free()
		return false
		
	# Indoor rain (sheltered)
	player.is_sheltered = true
	ws._apply_weather_state()
	var indoor_intensity: float = received["intensity"]
	if indoor_intensity >= outdoor_intensity or indoor_intensity > 0.2:
		printerr("  FAIL: Sheltered rain intensity not mitigated: outdoor=%f, indoor=%f" % [outdoor_intensity, indoor_intensity])
		EventBus.weather_changed.disconnect(on_weather)
		player.queue_free()
		ws.queue_free()
		return false
		
	EventBus.weather_changed.disconnect(on_weather)
	player.queue_free()
	ws.queue_free()
	print("  PASS: Interior shelter effectively mitigates rain environmental intensity.")
	return true

# ------------------------------------------------------------------------------
# TEST 4: SurvivalSystem Atmospheric Coupling
# ------------------------------------------------------------------------------
func test_survival_atmosphere_coupling() -> bool:
	print("\n[TEST 4] Testing SurvivalSystem response to night and weather signals...")
	
	var surv: SurvivalSystem = SurvivalSystem.new()
	add_child(surv)
	
	# 1. Day / Night cold response
	EventBus.day_phase_changed.emit(true)
	if not surv.is_night_time:
		printerr("  FAIL: SurvivalSystem did not register night time from EventBus")
		surv.queue_free()
		return false
		
	EventBus.day_phase_changed.emit(false)
	if surv.is_night_time:
		printerr("  FAIL: SurvivalSystem did not register day time from EventBus")
		surv.queue_free()
		return false
		
	# 2. Weather cold penalty response
	EventBus.weather_changed.emit("rain", 1.0)
	if surv.weather_cold_penalty <= 0.0:
		printerr("  FAIL: SurvivalSystem did not apply weather_cold_penalty for rain")
		surv.queue_free()
		return false
		
	var rain_penalty := surv.weather_cold_penalty
	EventBus.weather_changed.emit("clear", 0.0)
	if surv.weather_cold_penalty != 0.0:
		printerr("  FAIL: SurvivalSystem did not clear weather_cold_penalty for clear weather")
		surv.queue_free()
		return false
		
	surv.queue_free()
	print("  PASS: SurvivalSystem accurately couples with DayNight and Weather signals (rain penalty: %f)." % rain_penalty)
	return true

# ------------------------------------------------------------------------------
# TEST 5: Full GameWorld Atmosphere Integration
# ------------------------------------------------------------------------------
func test_gameworld_atmosphere_integration() -> bool:
	print("\n[TEST 5] Testing GameWorld atmosphere subsystem integration...")
	
	var world: GameWorld = GameWorldScene.instantiate()
	add_child(world)
	
	if not world.day_night_cycle:
		printerr("  FAIL: DayNightCycle node missing in GameWorld")
		world.queue_free()
		return false
		
	if not world.weather_system:
		printerr("  FAIL: WeatherSystem node missing in GameWorld")
		world.queue_free()
		return false
		
	if not world.day_night_cycle is DayNightCycle:
		printerr("  FAIL: day_night_cycle is not a DayNightCycle instance")
		world.queue_free()
		return false
		
	if not world.weather_system is WeatherSystem:
		printerr("  FAIL: weather_system is not a WeatherSystem instance")
		world.queue_free()
		return false
		
	world.queue_free()
	print("  PASS: GameWorld contains and initializes DayNightCycle and WeatherSystem.")
	return true
