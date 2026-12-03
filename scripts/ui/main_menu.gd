extends Control

## MainMenu Controller: Manages title screen, game creation, loading, and settings.

@onready var continue_button: Button = %ContinueButton
@onready var new_game_button: Button = %NewGameButton
@onready var settings_button: Button = %SettingsButton
@onready var exit_button: Button = %ExitButton

# Dialogs
@onready var new_game_dialog: PanelContainer = %NewGameDialog
@onready var settings_dialog: PanelContainer = %SettingsDialog
@onready var seed_input: LineEdit = %SeedInput
@onready var difficulty_option: OptionButton = %DifficultyOption
@onready var character_option: OptionButton = %CharacterOption
@onready var char_perk_label: Label = %CharacterPerkLabel
@onready var char_gear_label: Label = %CharacterGearLabel
@onready var char_desc_label: Label = %CharacterDescLabel
@onready var char_unlock_label: Label = %CharacterUnlockLabel
@onready var start_button: Button = %StartButton
@onready var cancel_new_game_btn: Button = %CancelNewGameButton
@onready var close_settings_btn: Button = %CloseSettingsButton
@onready var status_label: Label = %StatusLabel
@onready var volume_slider: HSlider = $SettingsDialog/Margin/VBox/HSlider

const SETTINGS_PATH := "user://settings.cfg"

func _ready() -> void:
	status_label.text = ""
	# Check if existing save exists
	update_continue_button()
	
	new_game_dialog.visible = false
	settings_dialog.visible = false
	_load_audio_settings()
	
	# Populate difficulty options
	difficulty_option.clear()
	difficulty_option.add_item("Novice (Easier survival, slower starvation)", GameState.Difficulty.NOVICE)
	difficulty_option.add_item("Regular (Standard survival experience)", GameState.Difficulty.REGULAR)
	difficulty_option.add_item("Veteran (High damage, harsh environment)", GameState.Difficulty.VETERAN)
	difficulty_option.select(GameState.Difficulty.REGULAR)
	
	# Populate character options
	_setup_character_options()
	
	# Connect signals
	continue_button.pressed.connect(_on_continue_pressed)
	new_game_button.pressed.connect(_on_new_game_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	
	start_button.pressed.connect(_on_start_game_pressed)
	cancel_new_game_btn.pressed.connect(_on_cancel_new_game)
	close_settings_btn.pressed.connect(_on_close_settings)
	if is_instance_valid(volume_slider):
		volume_slider.value_changed.connect(_on_volume_changed)
	
	# Randomize seed by default
	seed_input.text = str(randi() % 1000000)

func _on_cancel_new_game() -> void:
	new_game_dialog.visible = false

func _on_close_settings() -> void:
	settings_dialog.visible = false

func _load_audio_settings() -> void:
	var vol: float = 0.8
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		vol = float(cfg.get_value("audio", "master_volume", 0.8))
	vol = clampf(vol, 0.0, 1.0)
	if is_instance_valid(volume_slider):
		volume_slider.value = vol
	_apply_master_volume(vol)

func _on_volume_changed(val: float) -> void:
	_apply_master_volume(val)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "master_volume", val)
	cfg.save(SETTINGS_PATH)

func _apply_master_volume(val: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, val <= 0.001)
		if val > 0.001:
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(val))

func update_continue_button() -> void:
	var has_saved_data := SaveManager.has_save()
	continue_button.disabled = not has_saved_data
	if has_saved_data:
		continue_button.tooltip_text = "Resume your saved progress."
	else:
		continue_button.tooltip_text = "No saved game found."
		
	if SaveManager.has_character_profile():
		var prof := SaveManager.load_character_profile()
		var migrations: int = prof.get("island_migrations", 1)
		status_label.text = "★ EVACUATED VETERAN (WORLD %d): Ready to deploy into new procedural island with preserved gear & perks!" % migrations

func _on_new_game_pressed() -> void:
	settings_dialog.visible = false
	new_game_dialog.visible = true
	seed_input.text = str(randi() % 1000000)

func _on_continue_pressed() -> void:
	if not SaveManager.has_save():
		status_label.text = "No saved world found."
		update_continue_button()
		return
	status_label.text = "Loading saved world..."
	if not SaveManager.peek_and_apply_game_state():
		status_label.text = "Failed to read save file."
		update_continue_button()
		return
	SaveManager.pending_load = true
	_transition_to_game()

func _on_start_game_pressed() -> void:
	var seed_text := seed_input.text.strip_edges()
	var final_seed: int = int(seed_text) if seed_text.is_valid_int() else hash(seed_text)
	var chosen_diff: int = difficulty_option.get_selected_id()
	
	SaveManager.pending_load = false
	SaveManager.clear_character_profile()
	status_label.text = "Generating world (Seed: %d)..." % final_seed
	GameState.start_new_game(final_seed, chosen_diff as GameState.Difficulty)
	_transition_to_game()

func _transition_to_game() -> void:
	status_label.text = "Loading world..."
	get_tree().change_scene_to_file.call_deferred("res://scenes/world/game_world.tscn")

func _on_settings_pressed() -> void:
	new_game_dialog.visible = false
	settings_dialog.visible = true

func _on_exit_pressed() -> void:
	get_tree().quit()

func _setup_character_options() -> void:
	if not is_instance_valid(character_option):
		return
	character_option.clear()
	var keys = CharacterManager.get_character_keys() if has_node("/root/CharacterManager") else ["garry"]
	for i in range(keys.size()):
		var k: String = keys[i]
		var cdata: Dictionary = CharacterManager.get_character(k) if has_node("/root/CharacterManager") else {}
		var is_unlocked: bool = CharacterManager.is_character_unlocked(k) if has_node("/root/CharacterManager") else true
		var title: String = "%s (%s)" % [cdata.get("name", k), cdata.get("title", "Survivor")]
		if not is_unlocked:
			title += " [LOCKED]"
		character_option.add_item(title, i)
		character_option.set_item_metadata(i, k)
		
	character_option.item_selected.connect(_on_character_selected)
	character_option.select(0)
	_on_character_selected(0)

func _on_character_selected(index: int) -> void:
	var keys = CharacterManager.get_character_keys() if has_node("/root/CharacterManager") else ["garry"]
	var char_id: String = character_option.get_item_metadata(index) if character_option.get_item_metadata(index) else (keys[index] if index < keys.size() else "garry")
	var cdata: Dictionary = CharacterManager.get_character(char_id) if has_node("/root/CharacterManager") else {}
	var is_unlocked: bool = CharacterManager.is_character_unlocked(char_id) if has_node("/root/CharacterManager") else true
	
	GameState.selected_character_id = char_id
	
	if is_instance_valid(char_perk_label):
		char_perk_label.text = "INHERENT PERK: %s" % cdata.get("perk_name", "None")
	if is_instance_valid(char_gear_label):
		var gear_desc := ""
		for it in cdata.get("items", []):
			var iname: String = it.get("name", "Item")
			var count: int = it.get("count", 1)
			gear_desc += ("%dx %s, " % [count, iname]) if count > 1 else ("%s, " % iname)
		if gear_desc.ends_with(", "):
			gear_desc = gear_desc.left(gear_desc.length() - 2)
		char_gear_label.text = "STARTING GEAR: %s" % gear_desc
	if is_instance_valid(char_desc_label):
		char_desc_label.text = cdata.get("desc", "")
	if is_instance_valid(char_unlock_label):
		if is_unlocked:
			char_unlock_label.text = "STATUS: UNLOCKED & READY"
			char_unlock_label.add_theme_color_override("font_color", Color(0.4, 0.9, 0.4))
			start_button.disabled = false
		else:
			char_unlock_label.text = "STATUS: LOCKED (%s)" % cdata.get("unlock_desc", "")
			char_unlock_label.add_theme_color_override("font_color", Color(0.9, 0.4, 0.4))
			start_button.disabled = true
