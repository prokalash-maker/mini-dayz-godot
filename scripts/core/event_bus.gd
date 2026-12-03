extends Node

## EventBus: Global Decoupled Signal Dispatcher
## Ensures zero cyclic dependencies between Player, UI, AI, World, and Combat systems.

# --- Game Lifecycle Signals ---
signal game_started(seed_val: int, difficulty: int)
signal game_paused(is_paused: bool)
signal game_resumed()
signal game_over(reason: String)
signal request_main_menu()
signal toggle_minimap()
signal toggle_pause_menu()
signal toggle_perks()

# --- Player & Survival Signals ---
signal player_spawned(player: CharacterBody2D)
signal player_health_changed(current: float, max_val: float)
signal player_hunger_changed(current: float, max_val: float)
signal player_thirst_changed(current: float, max_val: float)
signal player_temperature_changed(current: float, max_val: float)
signal player_stamina_changed(current: float, max_val: float)
signal player_shivering_changed(is_shivering: bool)
signal player_cough_occurred(position: Vector2)
signal player_bleeding_changed(is_bleeding: bool)
signal player_sick_changed(is_sick: bool)
signal player_moved(position: Vector2)

# --- Inventory & Item Signals ---
signal toggle_inventory()
signal inventory_opened()
signal inventory_closed()
signal item_picked_up(item_data: Dictionary)
signal item_dropped(item_data: Dictionary, world_position: Vector2)
signal item_used(item_data: Dictionary)
signal weapon_equipped(weapon_data: Dictionary, slot_type: int)
signal weapon_ammo_changed(weapon_name: String, current_ammo: int, max_ammo: int)
signal interaction_prompt_updated(prompt_text: String)

# --- Combat & Noise Signals ---
signal weapon_fired(origin: Vector2, direction: Vector2, spread: float, damage: float)
signal melee_attacked(origin: Vector2, direction: Vector2, damage: float)
signal player_reload_started(duration: float)
signal player_reload_progress(progress: float)
signal player_reload_finished()
signal player_reload_canceled()
signal weapon_jammed(weapon_name: String)
signal entity_damaged(target: Node2D, damage: float, attacker: Node2D)
signal entity_died(target: Node2D, position: Vector2)
signal noise_emitted(origin: Vector2, radius: float, noise_type: String)

# --- Environment & World Signals ---
signal time_updated(normalized_time: float, hours: int, minutes: int)
signal day_phase_changed(is_night: bool)
signal weather_changed(weather_name: String, intensity: float)
signal chunk_loaded(chunk_coord: Vector2i)
signal chunk_unloaded(chunk_coord: Vector2i)
signal island_evacuated(island_index: int)
signal status_message_announced(message: String)

# --- Save & Load Signals ---
signal save_game_requested()
signal save_game_completed(success: bool)
signal load_game_requested()
signal load_game_completed(success: bool)
