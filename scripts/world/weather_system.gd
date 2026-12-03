extends Node2D

class_name WeatherSystem

## WeatherSystem: Procedural Weather Simulation & Environmental Effects
## Cycles between CLEAR, OVERCAST, RAIN, and STORM states on a 360s period (Mini DayZ match).
## Features CPUParticles2D rain streaks, interior roof shelter occlusion,
## realistic outdoor/indoor rain audio crossfading, lightning flashes, and cold debuff signals.
## Fully serializable via SaveManager.

enum WeatherType {
	CLEAR = 0,
	OVERCAST = 1,
	RAIN = 2,
	STORM = 3,
}

const RAIN_LOOP_STREAM := preload("res://asset/media/environment/rain_loop.ogg")
const RAIN_ROOF_STREAM := preload("res://asset/media/environment/rainroof.ogg")

@export var weather_check_interval: float = 60.0 # 1 minute check for dynamic atmosphere
@export var current_weather: WeatherType = WeatherType.CLEAR
@export var weather_intensity: float = 0.0
@export var enable_particles: bool = true
@export var enable_audio: bool = true

var weather_timer: float = 60.0
var lightning_timer: float = 0.0
var is_flashing: bool = false
var flash_duration: float = 0.1

var player_ref: Node2D = null
var rain_particles: CPUParticles2D
var outdoor_rain_player: AudioStreamPlayer
var roof_rain_player: AudioStreamPlayer
var canvas_layer: CanvasLayer
var flash_rect: ColorRect

func _ready() -> void:
	_setup_visuals()
	_setup_audio()
	
	EventBus.player_spawned.connect(_on_player_spawned)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		player_ref = players[0] as Node2D
		
	# Roll dynamic initial weather (or keep loaded state if deserializing)
	if current_weather == WeatherType.CLEAR:
		_roll_next_weather()
	else:
		_apply_weather_state()
	
	if has_node("/root/SaveManager"):
		SaveManager.register_provider("weather", self)

func _exit_tree() -> void:
	if EventBus.player_spawned.is_connected(_on_player_spawned):
		EventBus.player_spawned.disconnect(_on_player_spawned)

func _setup_visuals() -> void:
	# Rain CPUParticles2D
	rain_particles = CPUParticles2D.new()
	rain_particles.name = "RainParticles"
	rain_particles.amount = 250
	rain_particles.lifetime = 1.2
	rain_particles.preprocess = 0.5
	rain_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain_particles.emission_rect_extents = Vector2(960.0, 540.0)
	rain_particles.direction = Vector2(0.25, 1.0)
	rain_particles.spread = 5.0
	rain_particles.gravity = Vector2(0.0, 980.0)
	rain_particles.initial_velocity_min = 400.0
	rain_particles.initial_velocity_max = 600.0
	rain_particles.color = Color(0.75, 0.85, 0.95, 0.65)
	rain_particles.scale_amount_min = 1.5
	rain_particles.scale_amount_max = 3.0
	rain_particles.emitting = false
	rain_particles.z_index = 50
	add_child(rain_particles)
	
	# Lightning flash overlay
	canvas_layer = CanvasLayer.new()
	canvas_layer.name = "WeatherOverlay"
	canvas_layer.layer = 20
	add_child(canvas_layer)
	
	flash_rect = ColorRect.new()
	flash_rect.name = "FlashRect"
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(flash_rect)

func _setup_audio() -> void:
	if not enable_audio:
		return
		
	outdoor_rain_player = AudioStreamPlayer.new()
	outdoor_rain_player.name = "OutdoorRainAudio"
	outdoor_rain_player.stream = RAIN_LOOP_STREAM
	outdoor_rain_player.bus = "Ambient" if AudioServer.get_bus_index("Ambient") != -1 else "Master"
	outdoor_rain_player.volume_db = -80.0
	add_child(outdoor_rain_player)
	
	roof_rain_player = AudioStreamPlayer.new()
	roof_rain_player.name = "RoofRainAudio"
	roof_rain_player.stream = RAIN_ROOF_STREAM
	roof_rain_player.bus = "Ambient" if AudioServer.get_bus_index("Ambient") != -1 else "Master"
	roof_rain_player.volume_db = -80.0
	add_child(roof_rain_player)

func _on_player_spawned(p: CharacterBody2D) -> void:
	player_ref = p

func _process(delta: float) -> void:
	if not is_instance_valid(player_ref):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			player_ref = players[0] as Node2D

	# Follow player/camera
	if is_instance_valid(player_ref) and is_instance_valid(rain_particles):
		rain_particles.global_position = player_ref.global_position

	# Rain cooling effect on player when unsheltered
	if is_raining() and is_instance_valid(player_ref) and not is_player_sheltered():
		if "status" in player_ref and is_instance_valid(player_ref.status):
			var base_cooling: float = 1.4 if current_weather == WeatherType.STORM else 0.7
			var warmth: float = float(player_ref.get("warmth_bonus")) if player_ref.get("warmth_bonus") != null else 0.0
			var eff_cooling: float = maxf(0.1, base_cooling * (1.0 - clampf(warmth / 100.0, 0.0, 0.85)))
			player_ref.status.temperature -= eff_cooling * delta
		
	# Weather progression timer
	weather_timer -= delta
	if weather_timer <= 0.0:
		weather_timer = weather_check_interval
		_roll_next_weather()
		
	# Lightning during storms
	if current_weather == WeatherType.STORM:
		_process_storm_lightning(delta)
		
	# Dynamic audio/shelter updates
	_update_weather_audio(delta)

func _roll_next_weather() -> void:
	var roll := randf()
	if roll < 0.25:
		set_weather(WeatherType.CLEAR)
	elif roll < 0.45:
		set_weather(WeatherType.OVERCAST)
	elif roll < 0.80:
		set_weather(WeatherType.RAIN)
	else:
		set_weather(WeatherType.STORM)

func set_weather(type: WeatherType, intensity: float = -1.0) -> void:
	current_weather = type
	if intensity >= 0.0:
		weather_intensity = intensity
	else:
		match type:
			WeatherType.CLEAR: weather_intensity = 0.0
			WeatherType.OVERCAST: weather_intensity = 0.4
			WeatherType.RAIN: weather_intensity = 0.75
			WeatherType.STORM: weather_intensity = 1.0
			
	_apply_weather_state()

func _apply_weather_state() -> void:
	var is_raining := current_weather == WeatherType.RAIN or current_weather == WeatherType.STORM
	
	if is_instance_valid(rain_particles):
		rain_particles.emitting = is_raining and enable_particles
		if is_raining:
			rain_particles.amount = 200 if current_weather == WeatherType.STORM else 140
			
	if current_weather == WeatherType.STORM:
		lightning_timer = randf_range(6.0, 16.0)
		
	# Dispatch EventBus signal
	var weather_name := get_weather_name()
	var is_sheltered := is_player_sheltered()
	var effective_intensity: float = weather_intensity * (0.1 if is_sheltered else 1.0)
	EventBus.weather_changed.emit(weather_name, effective_intensity)

func _update_weather_audio(delta: float = 0.016) -> void:
	if not enable_audio or not is_instance_valid(outdoor_rain_player) or not is_instance_valid(roof_rain_player):
		return
		
	var is_raining := current_weather == WeatherType.RAIN or current_weather == WeatherType.STORM
	if not is_raining:
		if outdoor_rain_player.playing: outdoor_rain_player.stop()
		if roof_rain_player.playing: roof_rain_player.stop()
		return
		
	if not outdoor_rain_player.playing: outdoor_rain_player.play()
	if not roof_rain_player.playing: roof_rain_player.play()
	
	var sheltered := is_player_sheltered()
	var target_outdoor_db := -80.0 if sheltered else 0.0
	var target_roof_db := 0.0 if sheltered else -80.0
	var weight: float = 1.0 - exp(-6.0 * delta)
	
	outdoor_rain_player.volume_db = lerpf(outdoor_rain_player.volume_db, target_outdoor_db, weight)
	roof_rain_player.volume_db = lerpf(roof_rain_player.volume_db, target_roof_db, weight)

func _process_storm_lightning(delta: float) -> void:
	lightning_timer -= delta
	if lightning_timer <= 0.0:
		lightning_timer = randf_range(8.0, 20.0)
		trigger_lightning_flash()

func trigger_lightning_flash() -> void:
	if not is_instance_valid(flash_rect):
		return
		
	var tween := create_tween()
	if tween:
		# Double flash characteristic of realistic lightning
		tween.tween_property(flash_rect, "color:a", 0.85, 0.05)
		tween.tween_property(flash_rect, "color:a", 0.20, 0.08)
		tween.tween_property(flash_rect, "color:a", 0.95, 0.04)
		tween.tween_property(flash_rect, "color:a", 0.00, 0.35)
	if enable_audio and has_node("/root/AudioManager"):
		var thunder_sfx := load("res://asset/media/environment/treefall_1.ogg") as AudioStream
		if thunder_sfx and is_instance_valid(player_ref):
			AudioManager.play_2d(thunder_sfx, player_ref.global_position, -4.0, 0.42)

func is_player_sheltered() -> bool:
	if is_instance_valid(player_ref) and "is_sheltered" in player_ref:
		return bool(player_ref.is_sheltered)
	return false

func is_raining() -> bool:
	return current_weather == WeatherType.RAIN or current_weather == WeatherType.STORM

func get_weather_name() -> String:
	match current_weather:
		WeatherType.CLEAR: return "clear"
		WeatherType.OVERCAST: return "overcast"
		WeatherType.RAIN: return "rain"
		WeatherType.STORM: return "storm"
		_: return "clear"

# --- Save & Load Serialization ---
func serialize() -> Dictionary:
	return {
		"current_weather": int(current_weather),
		"weather_intensity": weather_intensity,
		"weather_timer": weather_timer
	}

func deserialize(data: Dictionary) -> void:
	if data.has("current_weather"):
		set_weather(data["current_weather"] as WeatherType, data.get("weather_intensity", -1.0))
	if data.has("weather_timer"):
		weather_timer = float(data["weather_timer"])
