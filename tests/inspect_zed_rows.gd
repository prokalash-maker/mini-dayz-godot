extends SceneTree

func _init() -> void:
	print("--- INSPECTING ROWS OF ZED_NORMAL_SKIN1.PNG ---")
	var img = Image.load_from_file("res://asset/images/zed/zed_normal_skin1.png")
	if not img:
		print("Failed to load image!")
		quit(1)
		
	var w = img.get_width()
	var h = img.get_height()
	var cols = w / 32
	var rows = h / 32
	print("Size: %dx%d, cols=%d, rows=%d" % [w, h, cols, rows])
	
	for r in range(rows):
		var pixels = 0
		for c in range(cols):
			for y in range(32):
				for x in range(32):
					var col = img.get_pixel((c * 32) + x, (r * 32) + y)
					if col.a > 0.05:
						pixels += 1
		print("Row %2d (frames %2d..%2d): pixels=%d" % [r, r * cols, (r * cols) + cols - 1, pixels])
	quit(0)
