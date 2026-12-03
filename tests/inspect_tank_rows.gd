extends SceneTree

func _init() -> void:
	print("--- INSPECTING TANK ROWS ---")
	var img = Image.load_from_file("res://asset/images/zed/zed_tank_skin.png")
	for r in range(10):
		var pixels = 0
		for c in range(4):
			for y in range(46):
				for x in range(46):
					var col = img.get_pixel((c * 46) + x, (r * 46) + y)
					if col.a > 0.05:
						pixels += 1
		print("Tank Row %2d: pixels=%d" % [r, pixels])
	quit(0)
