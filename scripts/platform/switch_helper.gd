extends Node

class_name SwitchHelper

## SwitchHelper: Dedicated Nintendo Switch 1 Optimization & Hardware Interface
## Accurately reflects Nintendo Switch 1 hardware specifications:
## - SoC: Nvidia Tegra X1 (ODNXT02-A2 / T210)
## - CPU: 4x ARM Cortex-A57 @ 1.02 GHz (4x A53 disabled)
## - GPU: 256 Maxwell CUDA Cores (307.2 - 384 MHz Handheld, 768 MHz Docked)
## - RAM: 4096 MB (4 GB) unified LPDDR4 @ 1600 MHz
##   * ~3,225 MB (3.15 - 3.2 GB) available to game applications
##   * ~871 MB reserved for Horizon OS and system services
## - Screen: 6.2" / 5.5" / 7.0" capacitive LCD/OLED @ 1280x720 60Hz

signal docked_mode_changed(is_docked: bool)
signal low_battery_warning(percentage: float)

# Hardware Profile Constants
const TOTAL_SYSTEM_RAM_MB: int = 4096
const USABLE_GAME_RAM_MB: int = 3225
const SYSTEM_RESERVED_RAM_MB: int = 871
const CPU_CORE_COUNT: int = 4
const GPU_CORE_COUNT: int = 256
const HANDHELD_WIDTH: int = 1280
const HANDHELD_HEIGHT: int = 720
const DOCKED_WIDTH: int = 1920
const DOCKED_HEIGHT: int = 1080

var is_switch: bool = false
var is_docked: bool = false
var last_battery_check_time: float = 0.0
const BATTERY_CHECK_INTERVAL: float = 30.0 # Check battery every 30s

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_detect_platform()
	_apply_platform_settings()
	
	# Connect to window resize events to detect docked/undocked transitions
	var vp := get_viewport()
	if vp:
		vp.size_changed.connect(_on_viewport_size_changed)

func _process(delta: float) -> void:
	last_battery_check_time += delta
	if last_battery_check_time >= BATTERY_CHECK_INTERVAL:
		last_battery_check_time = 0.0
		_check_battery()

func _detect_platform() -> void:
	var os := OS.get_name().to_lower()
	is_switch = (
		os == "switch" or 
		OS.has_feature("switch") or 
		OS.has_feature("nintendo") or 
		OS.has_feature("horizon")
	)

func _apply_platform_settings() -> void:
	if is_switch:
		# Lock physics ticks to consistent 60 Hz for smooth Switch pacing
		Engine.max_fps = 60
		Engine.physics_ticks_per_second = 60
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		
		# Handheld target 1280x720
		_on_viewport_size_changed()
		print("SwitchHelper: Running on Nintendo Switch hardware profile (4GB RAM, 3.2GB game pool).")
	else:
		print("SwitchHelper: Running on PC / Desktop profile with Nintendo Switch compatibility.")

func _on_viewport_size_changed() -> void:
	var vp := get_viewport()
	if not vp:
		return
	var v_size := vp.get_visible_rect().size
	# 1920x1080 = Docked, 1280x720 = Handheld
	var currently_docked := (v_size.y > 720.0 and not is_switch) or (v_size.x >= 1920.0)
	if currently_docked != is_docked:
		is_docked = currently_docked
		docked_mode_changed.emit(is_docked)
		print("SwitchHelper: Screen mode changed. Is Docked: ", is_docked)

func _check_battery() -> void:
	if OS.has_method("get_power_percent_left"):
		var percent: int = OS.call("get_power_percent_left")
		if percent >= 0 and percent <= 15:
			low_battery_warning.emit(percent)
			print("SwitchHelper WARNING: Low battery (%d%%)" % percent)

## Get current static memory usage in MB
static func get_memory_usage_mb() -> float:
	return float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

## Check if game is approaching memory pressure threshold (> 2500 MB)
static func is_memory_pressure_high() -> bool:
	return get_memory_usage_mb() > 2500.0

## Triggers controller vibration (Joy-Con / Pro Controller)
## duration_sec: duration in seconds
## weak_magnitude: high-frequency motor (0.0 to 1.0)
## strong_magnitude: low-frequency rumble motor (0.0 to 1.0)
static func rumble(device: int = 0, duration_sec: float = 0.15, weak_magnitude: float = 0.5, strong_magnitude: float = 0.5) -> void:
	Input.start_joy_vibration(device, weak_magnitude, strong_magnitude, duration_sec)

## Stops vibration on specified device
static func stop_rumble(device: int = 0) -> void:
	Input.stop_joy_vibration(device)
