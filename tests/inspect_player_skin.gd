extends SceneTree

func _init() -> void:
	print("--- INSPECTING ROWS OF PLAYER_SKIN_DEF_1.PNG ---")
	var img = Image.load_from_file("res://asset/images/character/player_skin/player_skin_def_1.png")
	if not img:
		print("Failed to load image!")
		quit(1)
		
	var w = img.get_width()
	var h = img.get_height()
	var cols = w / 32
	var rows = h / 32
	print("Player skin size: %dx%d, cols=%d, rows=%d" % [w, h, cols, rows])
	quit(0)
