extends Control

class_name GameOverUI

## GameOverUI: Authentic Mini DayZ death screen.
## Shows "YOU ARE DEAD" banner, survival statistics, and Restart button.

@onready var dead_banner: TextureRect = %DeadBanner
@onready var stats_label: Label = %StatsLabel
@onready var reason_label: Label = %ReasonLabel
@onready var restart_button: TextureButton = %RestartButton
@onready var main_menu_button: Button = get_node_or_null("%MainMenuButton")
@onready var anim_panel: Panel = %DarkenPanel

var _input_unlocked_at: int = 0
var _action_triggered: bool = false

func _ready() -> void:
	visible = false
	modulate.a = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	EventBus.game_over.connect(_on_game_over)
	
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)

func _exit_tree() -> void:
	if EventBus.game_over.is_connected(_on_game_over):
		EventBus.game_over.disconnect(_on_game_over)

func _on_game_over(reason: String) -> void:
	visible = true
	_action_triggered = false
	_input_unlocked_at = Time.get_ticks_msec() + 1000
	if reason_label:
		reason_label.text = reason
		
	var hours := int(GameState.time_survived / 3600.0)
	var minutes := int(fmod(GameState.time_survived, 3600.0) / 60.0)
	var time_str := "%dh %02dm" % [hours, minutes]
	var score := (GameState.days_survived * 100) + (GameState.zeds_killed * 10) + (GameState.bandits_killed * 25)
	
	if stats_label:
		stats_label.text = (
			"DAYS SURVIVED: %d\n" +
			"TIME SURVIVED: %s\n" +
			"INFECTED KILLED: %d\n" +
			"BANDITS KILLED: %d\n" +
			"SCORE: %d"
		) % [
			GameState.days_survived,
			time_str,
			GameState.zeds_killed,
			GameState.bandits_killed,
			score
		]
	
	# Fade in death screen
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.6).set_ease(Tween.EASE_OUT)

func _gui_input(event: InputEvent) -> void:
	if visible and Time.get_ticks_msec() >= _input_unlocked_at and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_restart_pressed()
		accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if visible and Time.get_ticks_msec() >= _input_unlocked_at:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)) or (event is InputEventJoypadButton and event.pressed):
			_on_restart_pressed()
			get_viewport().set_input_as_handled()

func _on_restart_pressed() -> void:
	if _action_triggered:
		return
	_action_triggered = true
	SaveManager.delete_save()
	SaveManager.clear_character_profile()
	if has_node("/root/PlayerStatus"):
		var ps: Node = get_node("/root/PlayerStatus")
		if ps.has_method("reset"):
			ps.reset()
	GameState.start_new_game(randi(), GameState.current_difficulty)
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/world/game_world.tscn")

func _on_main_menu_pressed() -> void:
	if _action_triggered:
		return
	_action_triggered = true
	SaveManager.delete_save()
	SaveManager.clear_character_profile()
	if has_node("/root/PlayerStatus"):
		var ps: Node = get_node("/root/PlayerStatus")
		if ps.has_method("reset"):
			ps.reset()
	GameState.return_to_main_menu()
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/main.tscn")
