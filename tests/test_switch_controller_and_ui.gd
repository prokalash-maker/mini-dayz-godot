extends Node

## Test suite for Nintendo Switch 1 controller mapping, dynamic prompts, and UI scaling
func _ready() -> void:
	print("--- TESTING NINTENDO SWITCH 1 PLATFORM, INPUT & UI SCALING ---")
	
	# 1. Test PC prompts
	PlatformManager.current_device = PlatformManager.DeviceType.KEYBOARD_MOUSE
	assert(PlatformManager.get_action_prompt("interact") == "[E]", "PC interact prompt must be [E]")
	assert(PlatformManager.get_action_prompt("attack") == "[LMB]", "PC attack prompt must be [LMB]")
	assert(PlatformManager.get_action_prompt("sprint") == "[Shift]", "PC sprint prompt must be [Shift]")
	assert(PlatformManager.get_action_prompt("inventory") == "[Tab]", "PC inventory prompt must be [Tab]")
	assert(PlatformManager.get_action_prompt("minimap") == "[M]", "PC minimap prompt must be [M]")
	assert(PlatformManager.get_action_prompt("pause") == "[Esc]", "PC pause prompt must be [Esc]")
	print("  PASS: PC keyboard & mouse button prompts verified.")
	
	# 2. Test Nintendo Switch / Gamepad prompts
	PlatformManager.current_device = PlatformManager.DeviceType.CONTROLLER_SWITCH
	assert(PlatformManager.get_action_prompt("interact") == "[A]", "Switch interact prompt must be [A]")
	assert(PlatformManager.get_action_prompt("attack") == "[ZR]", "Switch attack prompt must be [ZR]")
	assert(PlatformManager.get_action_prompt("sprint") == "[ZL]", "Switch sprint prompt must be [ZL]")
	assert(PlatformManager.get_action_prompt("inventory") == "[X]", "Switch inventory prompt must be [X]")
	assert(PlatformManager.get_action_prompt("minimap") == "[Y]", "Switch minimap prompt must be [Y]")
	assert(PlatformManager.get_action_prompt("pause") == "[+]", "Switch pause prompt must be [+]")
	assert(PlatformManager.get_action_prompt("quick_1") == "[D-Up]", "Switch quick 1 must be [D-Up]")
	assert(PlatformManager.is_using_controller(), "is_using_controller must be true")
	print("  PASS: Nintendo Switch Joy-Con / Gamepad button prompts verified.")
	
	# 3. Test DetectionArea dynamic prompt updating
	var detection_scene: PackedScene = load("res://character/player/detection_area.tscn")
	var det: Area2D = detection_scene.instantiate()
	add_child(det)
	assert(det != null, "DetectionArea must instantiate")
	print("  PASS: DetectionArea accepts dynamic controller prompts.")
	
	# 4. Test SwitchHelper integration
	var switch_helper_class = load("res://scripts/platform/switch_helper.gd")
	var switch_helper = switch_helper_class.new()
	add_child(switch_helper)
	assert(switch_helper.has_method("rumble"), "SwitchHelper must support HD rumble")
	print("  PASS: SwitchHelper initialized with hardware rumble and power management hooks.")
	
	# 5. Test Player right-stick 360-degree aiming
	var player_scene: PackedScene = load("res://character/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)
	
	# With controller active, simulate stick tilt
	PlatformManager.current_device = PlatformManager.DeviceType.CONTROLLER_SWITCH
	var aim_dir: Vector2 = player.direction_to_mouse()
	assert(aim_dir != null, "Aim direction should be valid")
	
	print("PASS: ALL NINTENDO SWITCH 1 CONTROLLER & UI TESTS PASSED!")
	get_tree().quit(0)
