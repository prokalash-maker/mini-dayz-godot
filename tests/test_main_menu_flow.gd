extends Node

func _ready() -> void:
	print("--- TESTING MAIN MENU TO GAMEPLAY FLOW ---")
	var menu_scene = load("res://scenes/main/main.tscn")
	var menu = menu_scene.instantiate()
	add_child(menu)
	
	print("MainMenu instantiated successfully.")
	assert(menu.has_node("%ContinueButton"), "ContinueButton must exist!")
	assert(menu.has_node("%NewGameButton"), "NewGameButton must exist!")
	assert(menu.has_node("%NewGameDialog"), "NewGameDialog must exist!")
	
	# Open new game dialog
	menu._on_new_game_pressed()
	assert(menu.new_game_dialog.visible, "NewGameDialog must become visible!")
	
	menu.seed_input.text = "777888"
	print("New game seed set to: ", menu.seed_input.text)
	
	# Start new game (sets seed and starts)
	menu._on_start_game_pressed()
	assert(GameState.world_seed == 777888, "World seed in GameState must match entered seed!")
	print("GameState seed verified: ", GameState.world_seed)
	
	menu.queue_free()
	print("--- MAIN MENU FLOW TEST PASSED (Code 0) ---")
	get_tree().quit(0)
