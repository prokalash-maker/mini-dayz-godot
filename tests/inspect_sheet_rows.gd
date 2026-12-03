extends SceneTree

func _init() -> void:
	print("--- INSPECTING ROWS DETAIL ---")
	_inspect_file("res://asset/images/character/player_skin/player_skin_def_1.png", 32, 32)
	_inspect_file("res://asset/images/character/bandit_skin.png", 32, 32)
	_inspect_file("res://asset/images/character/player_skin/player_skin_bandit.png", 32, 32)
	_inspect_file("res://asset/images/zed/zed_normal_skin1.png", 32, 32)
	quit(0)

func _inspect_file(path: String, fw: int, fh: int) -> void:
	print("\n=== " + path + " ===")
	var img = Image.load_from_file(path)
	if not img:
		print("Failed to load")
		return
	var cols = img.get_width() / fw
	var rows = img.get_height() / fh
	print("Size: %dx%d, cols=%d, rows=%d" % [img.get_width(), img.get_height(), cols, rows])
	
	# For each row and col, let's find the bounding box of non-transparent pixels
	for r in range(rows):
		var row_str = "Row %2d: " % r
		for c in range(cols):
			var min_x = 99
			var max_x = -1
			var min_y = 99
			var max_y = -1
			var count = 0
			for y in range(fh):
				for x in range(fw):
					var a = img.get_pixel((c * fw) + x, (r * fh) + y).a
					if a > 0.1:
						count += 1
						if x < min_x: min_x = x
						if x > max_x: max_x = x
						if y < min_y: min_y = y
						if y > max_y: max_y = y
			if count > 0:
				row_str += "C%d:[x:%2d..%2d, y:%2d..%2d] " % [c, min_x, max_x, min_y, max_y]
			else:
				row_str += "C%d:[EMPTY] " % c
		print(row_str)
