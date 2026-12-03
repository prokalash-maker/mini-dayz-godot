extends Node

## GameState: Central manager for match state, difficulty, seed, and gameplay stats.

enum MatchState {
	MENU,
	PLAYING,
	PAUSED,
	GAME_OVER
}

enum Difficulty {
	NOVICE = 0,
	REGULAR = 1,
	VETERAN = 2
}

# --- State Variables ---
var current_state: MatchState = MatchState.MENU
var current_difficulty: Difficulty = Difficulty.REGULAR
var world_seed: int = 12345
var is_game_active: bool = false
var selected_character_id: String = "garry"

# --- Progression & Metrics ---
var time_survived: float = 0.0
var days_survived: int = 0
var zeds_killed: int = 0
var zombies_killed: int:
	get: return zeds_killed
	set(v): zeds_killed = v
var bandits_killed: int = 0
var islands_cleared: int = 0
var food_eaten: int = 0
var water_drank: int = 0
var distance_traveled: float = 0.0

# --- Difficulty Multipliers (from Source A balance tables) ---
const DIFFICULTY_RATES := {
	Difficulty.NOVICE: {
		"starve_rate": 1.0,
		"thirst_rate": 1.0,
		"regen_rate": 2.0,
		"zed_dmg_mult": 0.7,
		"name": "Novice"
	},
	Difficulty.REGULAR: {
		"starve_rate": 1.25,
		"thirst_rate": 1.25,
		"regen_rate": 1.75,
		"zed_dmg_mult": 1.0,
		"name": "Regular"
	},
	Difficulty.VETERAN: {
		"starve_rate": 1.75,
		"thirst_rate": 1.75,
		"regen_rate": 1.5,
		"zed_dmg_mult": 1.3,
		"name": "Veteran"
	}
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if current_state == MatchState.PLAYING:
		time_survived += delta

func start_new_game(seed_val: int = 0, diff: Difficulty = Difficulty.REGULAR) -> void:
	if seed_val == 0:
		seed_val = randi()
	world_seed = seed_val
	current_difficulty = diff
	
	# Reset metrics
	time_survived = 0.0
	days_survived = 0
	zeds_killed = 0
	bandits_killed = 0
	islands_cleared = 0
	food_eaten = 0
	water_drank = 0
	distance_traveled = 0.0
	
	current_state = MatchState.PLAYING
	is_game_active = true
	get_tree().paused = false
	
	if has_node("/root/PerkManager"):
		PerkManager.reset()
	
	if has_node("/root/PlayerStatus"):
		var ps: Node = get_node("/root/PlayerStatus")
		if ps.has_method("reset"):
			ps.reset()
	
	EventBus.game_started.emit(world_seed, current_difficulty)

func pause_game() -> void:
	if current_state == MatchState.PLAYING:
		current_state = MatchState.PAUSED
		get_tree().paused = true
		EventBus.game_paused.emit(true)

func resume_game() -> void:
	if current_state == MatchState.PAUSED:
		current_state = MatchState.PLAYING
		get_tree().paused = false
		EventBus.game_paused.emit(false)
		EventBus.game_resumed.emit()

func trigger_game_over(reason: String = "You died") -> void:
	current_state = MatchState.GAME_OVER
	is_game_active = false
	EventBus.game_over.emit(reason)

func return_to_main_menu() -> void:
	current_state = MatchState.MENU
	is_game_active = false
	get_tree().paused = false
	EventBus.request_main_menu.emit()

func get_difficulty_data() -> Dictionary:
	return DIFFICULTY_RATES.get(current_difficulty, DIFFICULTY_RATES[Difficulty.REGULAR])

func get_survival_score() -> int:
	return (days_survived * 100) + (zeds_killed * 10) + (bandits_killed * 25)

func serialize() -> Dictionary:
	return {
		"world_seed": world_seed,
		"difficulty": int(current_difficulty),
		"selected_character_id": selected_character_id,
		"time_survived": time_survived,
		"days_survived": days_survived,
		"zeds_killed": zeds_killed,
		"bandits_killed": bandits_killed,
		"islands_cleared": islands_cleared,
		"food_eaten": food_eaten,
		"water_drank": water_drank,
		"distance_traveled": distance_traveled
	}

func deserialize(data: Dictionary) -> void:
	world_seed = data.get("world_seed", 12345)
	current_difficulty = data.get("difficulty", Difficulty.REGULAR) as Difficulty
	selected_character_id = str(data.get("selected_character_id", "garry"))
	time_survived = data.get("time_survived", 0.0)
	days_survived = data.get("days_survived", 0)
	zeds_killed = data.get("zeds_killed", 0)
	bandits_killed = data.get("bandits_killed", 0)
	islands_cleared = data.get("islands_cleared", 0)
	food_eaten = data.get("food_eaten", 0)
	water_drank = data.get("water_drank", 0)
	distance_traveled = data.get("distance_traveled", 0.0)
	current_state = MatchState.PLAYING
	is_game_active = true
