extends SceneTree

func _init() -> void:
	print("--- INSPECTING ROW VISUALS OF ZED_NORMAL_SKIN1 ---")
	var img = Image.load_from_file("res://asset/images/zed/zed_normal_skin1.png")
	# Let's inspect the bounding box of non-transparent pixels in each row
	for r in range(14):
		var min_x = 999
		var max_x = -1
		var min_y = 999
		var max_y = -1
		for c in range(4):
			for y in range(32):
				for x in range(32):
					var col = img.get_pixel((c * 32) + x, (r * 32) + y)
					if col.a > 0.1:
						min_x = mini(min_x, x)
						max_x = maxi(max_x, x)
						min_y = mini(min_y, y)
						max_y = maxi(max_y, y)
		print("Row %2d: x=[%2d..%2d], y=[%2d..%2d], height=%2d" % [r, min_x, max_x, min_y, max_y, max_y - min_y + 1])
	quit(0)
