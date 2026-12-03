extends SceneTree

func _init() -> void:
	print("--- INSPECTING ROWS OF BANDIT_SKIN.PNG ---")
	var img = Image.load_from_file("res://asset/images/character/bandit_skin.png")
	if not img:
		print("Failed to load image!")
		quit(1)
		
	var w = img.get_width()
	var h = img.get_height()
	var cols = w / 32
	var rows = h / 32
	print("Size: %dx%d, cols=%d, rows=%d" % [w, h, cols, rows])
	
	for r in range(rows):
		var non_transparent_pixels = 0
		for c in range(cols):
			for y in range(32):
				for x in range(32):
					var col = img.get_pixel((c * 32) + x, (r * 32) + y)
					if col.a > 0.05:
						non_transparent_pixels += 1
		print("Row %d (frames %d..%d): non_transparent_pixels=%d" % [r, r * cols, (r * cols) + cols - 1, non_transparent_pixels])
	quit(0)
