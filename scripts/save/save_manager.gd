extends Node

## SaveManager: Handles persistent versioned game state saving and loading.

const SAVE_VERSION := 1
const DEFAULT_SAVE_PATH := "user://minidayz_save.json"

# Registered sub-system providers for modular state serialization
var state_providers: Dictionary = {}
var pending_load: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.save_game_requested.connect(_on_save_requested)
	EventBus.load_game_requested.connect(_on_load_requested)

func _exit_tree() -> void:
	if EventBus.save_game_requested.is_connected(_on_save_requested):
		EventBus.save_game_requested.disconnect(_on_save_requested)
	if EventBus.load_game_requested.is_connected(_on_load_requested):
		EventBus.load_game_requested.disconnect(_on_load_requested)

func _on_save_requested() -> void:
	save_game()

func _on_load_requested() -> void:
	load_game()

func register_provider(provider_id: String, provider: Object) -> void:
	state_providers[provider_id] = provider

func unregister_provider(provider_id: String) -> void:
	state_providers.erase(provider_id)

func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)

func peek_and_apply_game_state(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return false
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return false
	var data: Dictionary = json.data as Dictionary
	if data.has("game_state") and data["game_state"] is Dictionary:
		GameState.deserialize(data["game_state"] as Dictionary)
		return true
	return false

func delete_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	if FileAccess.file_exists(path):
		var global_path := ProjectSettings.globalize_path(path)
		var err := DirAccess.remove_absolute(global_path)
		if err != OK and FileAccess.file_exists(path):
			var base_dir := path.get_base_dir()
			var dir := DirAccess.open(base_dir)
			if dir:
				err = dir.remove(path.get_file())
		return err == OK
	return true

func create_save_data() -> Dictionary:
	var root := {
		"save_version": SAVE_VERSION,
		"timestamp": Time.get_datetime_string_from_system(true),
		"game_state": GameState.serialize(),
		"components": {}
	}
	
	for id in state_providers:
		var provider: Object = state_providers[id]
		if is_instance_valid(provider) and provider.has_method("serialize"):
			root["components"][id] = provider.serialize()
			
	return root

func save_game(path: String = DEFAULT_SAVE_PATH) -> bool:
	var data := create_save_data()
	var json_string := JSON.stringify(data, "  ")
	
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		var err := FileAccess.get_open_error()
		push_error("Failed to open save file '%s' for writing. Error code: %d" % [path, err])
		EventBus.save_game_completed.emit(false)
		return false
		
	file.store_string(json_string)
	file.close()
	
	EventBus.save_game_completed.emit(true)
	return true

func load_game(path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Save file '%s' does not exist." % path)
		EventBus.load_game_completed.emit(false)
		return {}
		
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("Failed to open save file '%s' for reading." % path)
		EventBus.load_game_completed.emit(false)
		return {}
		
	var json_text := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	var parse_err := json.parse(json_text)
	if parse_err != OK:
		push_error("JSON parse error in save file '%s' at line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		EventBus.load_game_completed.emit(false)
		return {}
		
	var data: Dictionary = json.data as Dictionary
	if not data.has("save_version"):
		push_error("Corrupted save file: missing 'save_version'.")
		EventBus.load_game_completed.emit(false)
		return {}
		
	# Version migration handling if needed
	var version: int = data.get("save_version", 0)
	if version > SAVE_VERSION:
		push_warning("Save version %d is newer than current version %d." % [version, SAVE_VERSION])
		
	# Restore GameState
	if data.has("game_state"):
		GameState.deserialize(data["game_state"])
		
	# Restore registered providers
	var components: Dictionary = data.get("components", {})
	for id in components:
		if state_providers.has(id):
			var provider: Object = state_providers[id]
			if is_instance_valid(provider) and provider.has_method("deserialize"):
				provider.deserialize(components[id])
				
	EventBus.load_game_completed.emit(true)
	return data

const CHARACTER_PROFILE_PATH := "user://character_profile.json"

## Saves only the character (stats, equipment, inventory) for world-to-world persistence
func save_character_profile(player: Object) -> bool:
	if not is_instance_valid(player) or not player.has_method("serialize"):
		return false
	var prev_migrations: int = 0
	if has_character_profile():
		var prev_prof: Dictionary = load_character_profile()
		prev_migrations = int(prev_prof.get("island_migrations", 0))
	var profile: Dictionary = player.serialize()
	profile.erase("position_x")
	profile.erase("position_y")
	profile["island_migrations"] = maxi(prev_migrations + 1, GameState.islands_cleared)
	profile["saved_timestamp"] = Time.get_datetime_string_from_system(true)
	profile["islands_cleared"] = GameState.islands_cleared
	
	# Preserve survival skills and perks across world evacuations
	if has_node("/root/PerkManager"):
		var perk_mgr = get_node("/root/PerkManager")
		if perk_mgr and perk_mgr.has_method("serialize"):
			profile["perks"] = perk_mgr.serialize()
	
	var file := FileAccess.open(CHARACTER_PROFILE_PATH, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(profile, "  "))
	file.close()
	return true

func load_character_profile() -> Dictionary:
	if not FileAccess.file_exists(CHARACTER_PROFILE_PATH):
		return {}
	var file := FileAccess.open(CHARACTER_PROFILE_PATH, FileAccess.READ)
	if not file:
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) == OK and json.data is Dictionary:
		return json.data as Dictionary
	return {}

func has_character_profile() -> bool:
	return FileAccess.file_exists(CHARACTER_PROFILE_PATH)

func clear_character_profile() -> void:
	if FileAccess.file_exists(CHARACTER_PROFILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CHARACTER_PROFILE_PATH))

