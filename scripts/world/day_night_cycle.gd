extends CanvasModulate

class_name DayNightCycle

## DayNightCycle: Procedural Day/Night Progression & Ambient Lighting System
## Simulates a 24-hour virtual clock (720s period matching Mini DayZ).
## Smoothly interpolates CanvasModulate ambient colors across dawn, day, dusk, and night.
## Manages day/night ambient audio streams and dispatches global EventBus signals.
## Fully serializable via SaveManager.

var day_ambient_stream: AudioStream = preload("res://asset/media/environment/ambient.ogg")
var night_ambient_stream: AudioStream = preload("res://asset/media/environment/night_loop.ogg")

@export var day_duration_seconds: float = 720.0 # 12 real minutes per full day
@export var current_time: float = 240.0 # Starts at 08:00 AM (240 / 720 = 8 / 24)
@export var time_scale: float = 1.0
@export var enable_audio: bool = true

var prev_is_night: bool = false
var day_audio_player: AudioStreamPlayer
var night_audio_player: AudioStreamPlayer
var _player_ref: WeakRef = null

# Atmospheric color keyframes across the 24h cycle
const COLOR_KEYS: Array[Dictionary] = [
	{"time": 0.000, "color": Color(0.12, 0.14, 0.25, 1.0)}, # 00:00 Midnight
	{"time": 0.125, "color": Color(0.12, 0.14, 0.25, 1.0)}, # 03:00 Deep Night
	{"time": 0.208, "color": Color(0.35, 0.30, 0.45, 1.0)}, # 05:00 Pre-dawn
	{"time": 0.271, "color": Color(0.95, 0.70, 0.50, 1.0)}, # 06:30 Sunrise
	{"time": 0.333, "color": Color(0.98, 0.95, 0.90, 1.0)}, # 08:00 Morning
	{"time": 0.500, "color": Color(1.00, 1.00, 1.00, 1.0)}, # 12:00 Noon
	{"time": 0.708, "color": Color(1.00, 0.95, 0.88, 1.0)}, # 17:00 Afternoon
	{"time": 0.792, "color": Color(0.85, 0.55, 0.40, 1.0)}, # 19:00 Sunset
	{"time": 0.854, "color": Color(0.35, 0.30, 0.45, 1.0)}, # 20:30 Dusk
	{"time": 0.917, "color": Color(0.14, 0.16, 0.28, 1.0)}, # 22:00 Night
	{"time": 1.000, "color": Color(0.12, 0.14, 0.25, 1.0)}, # 24:00 Next Midnight
]

func _ready() -> void:
	add_to_group("day_night_cycle")
	_setup_audio()
	prev_is_night = is_night()
	_update_lighting(0.0)
	
	EventBus.player_spawned.connect(_on_player_spawned)
	if has_node("/root/SaveManager"):
		SaveManager.register_provider("day_night", self)

func _exit_tree() -> void:
	if EventBus.player_spawned.is_connected(_on_player_spawned):
		EventBus.player_spawned.disconnect(_on_player_spawned)
	if has_node("/root/SaveManager"):
		SaveManager.unregister_provider("day_night")

func _on_player_spawned(p: CharacterBody2D) -> void:
	_player_ref = weakref(p) if is_instance_valid(p) else null

func _setup_audio() -> void:
	if not enable_audio:
		return
	
	day_audio_player = AudioStreamPlayer.new()
	day_audio_player.name = "DayAmbience"
	day_audio_player.stream = day_ambient_stream
	day_audio_player.bus = "Ambient" if AudioServer.get_bus_index("Ambient") != -1 else "Master"
	add_child(day_audio_player)
	
	night_audio_player = AudioStreamPlayer.new()
	night_audio_player.name = "NightAmbience"
	night_audio_player.stream = night_ambient_stream
	night_audio_player.bus = "Ambient" if AudioServer.get_bus_index("Ambient") != -1 else "Master"
	add_child(night_audio_player)
	
	if day_ambient_stream and "loop" in day_ambient_stream:
		day_ambient_stream.set("loop", true)
	if night_ambient_stream and "loop" in night_ambient_stream:
		night_ambient_stream.set("loop", true)

	if not is_night():
		day_audio_player.volume_db = 0.0
		night_audio_player.volume_db = -80.0
	else:
		day_audio_player.volume_db = -80.0
		night_audio_player.volume_db = 0.0
		
	day_audio_player.play()
	night_audio_player.play()

func _process(delta: float) -> void:
	_update_lighting(delta)

func _update_lighting(delta: float) -> void:
	current_time = fmod(current_time + (delta * time_scale), day_duration_seconds)
	if current_time < 0.0:
		current_time += day_duration_seconds
		
	var norm_time := get_normalized_time()
	var hours := get_virtual_hour()
	var minutes := get_virtual_minute()
	var currently_night := is_night()
	
	# Apply ambient modulate color (with NVG green phosphor override if active at night)
	var base_ambient: Color = get_ambient_color(norm_time)
	if currently_night and is_nvg_active():
		color = Color(0.35, 1.35, 0.55, 1.0)
	else:
		color = base_ambient
	
	# Emit time updates
	EventBus.time_updated.emit(norm_time, hours, minutes)
	
	# Check day/night transition
	if currently_night != prev_is_night:
		prev_is_night = currently_night
		EventBus.day_phase_changed.emit(currently_night)
		_crossfade_audio(currently_night)

func is_nvg_active() -> bool:
	var player: Object = _player_ref.get_ref() if _player_ref != null else null
	if not is_instance_valid(player) and get_tree():
		var found: Node = get_tree().get_first_node_in_group("player")
		if is_instance_valid(found):
			_player_ref = weakref(found)
			player = found
	if is_instance_valid(player) and player.has_method("has_nvg_equipped"):
		return player.has_nvg_equipped()
	return false

func get_normalized_time() -> float:
	return fmod(current_time, day_duration_seconds) / day_duration_seconds

func get_virtual_hour() -> int:
	var total_hours := get_normalized_time() * 24.0
	return int(total_hours) % 24

func get_virtual_minute() -> int:
	var total_hours := get_normalized_time() * 24.0
	return int((total_hours - float(get_virtual_hour())) * 60.0)

func is_night() -> bool:
	var h := get_virtual_hour()
	return h >= 20 or h < 6

func set_time(hour: int, minute: int = 0) -> void:
	var target_norm := (float(hour) + (float(minute) / 60.0)) / 24.0
	current_time = target_norm * day_duration_seconds
	_update_lighting(0.0)

func get_ambient_color(norm_time: float) -> Color:
	var t := clampf(norm_time, 0.0, 1.0)
	
	for i in range(COLOR_KEYS.size() - 1):
		var k1: Dictionary = COLOR_KEYS[i]
		var k2: Dictionary = COLOR_KEYS[i + 1]
		var t1: float = k1["time"]
		var t2: float = k2["time"]
		
		if t >= t1 and t <= t2:
			var span := t2 - t1
			var factor := (t - t1) / span if span > 0.0 else 0.0
			return (k1["color"] as Color).lerp(k2["color"] as Color, factor)
			
	return COLOR_KEYS[0]["color"]

func _crossfade_audio(to_night: bool) -> void:
	if not enable_audio or not is_instance_valid(day_audio_player) or not is_instance_valid(night_audio_player):
		return
		
	var target_day_db := -80.0 if to_night else 0.0
	var target_night_db := 0.0 if to_night else -80.0
	
	var tween := create_tween()
	if tween:
		tween.tween_property(day_audio_player, "volume_db", target_day_db, 4.0)
		tween.parallel().tween_property(night_audio_player, "volume_db", target_night_db, 4.0)

# --- Save & Load Serialization ---
func serialize() -> Dictionary:
	return {
		"current_time": current_time,
		"day_duration_seconds": day_duration_seconds,
		"is_night": is_night()
	}

func deserialize(data: Dictionary) -> void:
	if data.has("current_time"):
		current_time = float(data["current_time"])
	if data.has("day_duration_seconds"):
		day_duration_seconds = float(data["day_duration_seconds"])
	_update_lighting(0.0)
