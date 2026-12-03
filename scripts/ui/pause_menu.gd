extends Control

class_name PauseMenu

## PauseMenu: Authentic Mini DayZ In-Game Pause & Settings Menu.
## Allows pausing the simulation, saving progress, viewing the map,
## or returning to the main menu.

@onready var resume_btn: Button = %ResumeButton
@onready var map_btn: Button = %MapButton
@onready var save_btn: Button = %SaveButton
@onready var menu_btn: Button = %MainMenuButton
@onready var quit_btn: Button = %QuitButton
@onready var status_lbl: Label = %StatusLabel
@onready var stats_lbl: Label = %StatsLabel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	
	EventBus.toggle_pause_menu.connect(toggle_pause)
	
	if resume_btn: resume_btn.pressed.connect(_on_resume_pressed)
	if map_btn: map_btn.pressed.connect(_on_map_pressed)
	if save_btn: save_btn.pressed.connect(_on_save_pressed)
	if menu_btn: menu_btn.pressed.connect(_on_main_menu_pressed)
	if quit_btn: quit_btn.pressed.connect(_on_quit_pressed)

func _exit_tree() -> void:
	if EventBus.toggle_pause_menu.is_connected(toggle_pause):
		EventBus.toggle_pause_menu.disconnect(toggle_pause)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu") or (visible and event.is_action_pressed("ui_cancel")):
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	if visible:
		resume_game()
	else:
		pause_game()

func pause_game() -> void:
	visible = true
	GameState.pause_game()
	if not get_tree().paused:
		get_tree().paused = true
		EventBus.game_paused.emit(true)
	
	if resume_btn:
		resume_btn.grab_focus()
	
	if status_lbl:
		status_lbl.text = ""
	if stats_lbl:
		stats_lbl.text = "DAYS SURVIVED: %d  |  ZED KILLS: %d  |  SCORE: %d" % [
			GameState.days_survived,
			GameState.zeds_killed,
			GameState.get_survival_score()
		]

func resume_game() -> void:
	visible = false
	GameState.resume_game()
	if get_tree().paused:
		get_tree().paused = false
		EventBus.game_paused.emit(false)

func _on_resume_pressed() -> void:
	resume_game()

func _on_map_pressed() -> void:
	resume_game()
	EventBus.toggle_minimap.emit()

func _on_save_pressed() -> void:
	if status_lbl:
		status_lbl.text = "Saving progress..."
	var success := SaveManager.save_game()
	if status_lbl:
		status_lbl.text = "GAME SAVED SUCCESSFULLY!" if success else "FAILED TO SAVE GAME!"

func _on_main_menu_pressed() -> void:
	GameState.return_to_main_menu()
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/main.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
