extends Node

## PlatformManager: Nintendo Switch 1 & Cross-Platform Input/Display Manager
## Handles dynamic input device switching (Keyboard/Mouse vs Controller/Joy-Con),
## button prompt translations ([E] -> [A], [Tab] -> [X]), and UI scaling for 720p handheld mode.

signal input_device_changed(device_type: String)

enum DeviceType {
	KEYBOARD_MOUSE,
	CONTROLLER_SWITCH,
	CONTROLLER_GENERIC
}

var current_device: DeviceType = DeviceType.KEYBOARD_MOUSE
var is_handheld_mode: bool = false
var is_switch_platform: bool = false

# Nintendo Switch standard layout button labels
const SWITCH_PROMPTS := {
	"interact": "[A]",
	"attack": "[ZR]",
	"sprint": "[ZL]",
	"aim": "[R Stick]",
	"inventory": "[X]",
	"minimap": "[Y]",
	"pause": "[+]",
	"quick_1": "[D-Up]",
	"quick_2": "[D-Right]",
	"quick_3": "[D-Down]",
	"perks": "[R3]",
	"radial_menu": "[L]",
	"cancel": "[B]"
}

# PC Keyboard & Mouse layout button labels
const PC_PROMPTS := {
	"interact": "[E]",
	"attack": "[LMB]",
	"sprint": "[Shift]",
	"aim": "[RMB]",
	"inventory": "[Tab]",
	"minimap": "[M]",
	"pause": "[Esc]",
	"quick_1": "[1]",
	"quick_2": "[2]",
	"quick_3": "[3]",
	"perks": "[P]",
	"radial_menu": "[Q]",
	"cancel": "[Esc]"
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Detect platform OS
	var os_name := OS.get_name().to_lower()
	if os_name == "switch" or OS.has_feature("switch") or OS.has_feature("nintendo"):
		is_switch_platform = true
		current_device = DeviceType.CONTROLLER_SWITCH
		is_handheld_mode = true
	else:
		# Check if game controller is already plugged in
		if Input.get_connected_joypads().size() > 0:
			current_device = DeviceType.CONTROLLER_SWITCH
		else:
			current_device = DeviceType.KEYBOARD_MOUSE
			
	_check_screen_scaling()
	if get_viewport() and not get_viewport().size_changed.is_connected(_check_screen_scaling):
		get_viewport().size_changed.connect(_check_screen_scaling)

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		if current_device != DeviceType.KEYBOARD_MOUSE:
			current_device = DeviceType.KEYBOARD_MOUSE
			input_device_changed.emit("keyboard")
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		# Filter minor stick drift (< 0.25)
		if event is InputEventJoypadMotion and absf(event.axis_value) < 0.25:
			return
		if current_device != DeviceType.CONTROLLER_SWITCH:
			current_device = DeviceType.CONTROLLER_SWITCH
			input_device_changed.emit("controller")

## Returns formatted prompt string for any action (e.g. "[E]" on PC, "[A]" on Switch)
func get_action_prompt(action: String) -> String:
	if current_device == DeviceType.CONTROLLER_SWITCH:
		return SWITCH_PROMPTS.get(action, "[A]")
	else:
		return PC_PROMPTS.get(action, "[E]")

## Returns whether currently using any gamepad controller
func is_using_controller() -> bool:
	return current_device != DeviceType.KEYBOARD_MOUSE

## Checks viewport resolution to determine handheld 720p scaling vs docked/desktop 1080p
func _check_screen_scaling() -> void:
	var vp := get_viewport()
	if not vp:
		return
	var size := vp.get_visible_rect().size
	if size.y <= 720.0 or is_switch_platform:
		is_handheld_mode = true
	else:
		is_handheld_mode = false

## Get recommended UI scale factor for crisp rendering on Switch 1 6.2" screen
func get_ui_scale_factor() -> float:
	return 1.15 if is_handheld_mode else 1.0

## Triggers controller vibration (Joy-Con / Pro Controller / Gamepad)
func rumble(device: int = 0, duration_sec: float = 0.15, weak_magnitude: float = 0.5, strong_magnitude: float = 0.5) -> void:
	Input.start_joy_vibration(device, weak_magnitude, strong_magnitude, duration_sec)

func stop_rumble(device: int = 0) -> void:
	Input.stop_joy_vibration(device)
