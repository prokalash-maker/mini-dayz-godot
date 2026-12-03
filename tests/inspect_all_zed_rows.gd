extends SceneTree

func _init() -> void:
	print("--- INSPECTING SCREAMER AND TANK ROWS ---")
	_inspect_rows("res://asset/images/zed/zed_screamer.png", 32, 32)
	_inspect_rows("res://asset/images/zed/zed_tank_skin.png", 46, 46)
	quit(0)

func _inspect_rows(path: String, fw: int, fh: int) -> void:
	print("\n=== " + path + " ===")
	var img = Image.load_from_file(path)
	var cols = img.get_width() / fw
	var rows = img.get_height() / fh
	print("Size: %dx%d -> cols=%d, rows=%d" % [img.get_width(), img.get_height(), cols, rows])
	for r in range(rows):
		var min_y = 99
		var max_y = -1
		for c in range(cols):
			for y in range(fh):
				for x in range(fw):
					var a = img.get_pixel((c * fw) + x, (r * fh) + y).a
					if a > 0.1:
						if y < min_y: min_y = y
						if y > max_y: max_y = y
		print("Row %2d: y range = %2d .. %2d" % [r, min_y, max_y])
