extends SceneTree

func _init() -> void:
	print("--- INSPECTING FRAME PIXEL BOUNDS ---")
	var paths = [
		"res://asset/images/character/player_skin/player_skin_def_1.png",
		"res://asset/images/character/player_skin/player_skin_bandit.png",
		"res://asset/images/character/bandit_skin.png",
		"res://asset/images/zed/zed_normal_skin1.png",
		"res://asset/images/zed/zed_fast_skin1.png",
		"res://asset/images/zed/zed_screamer.png",
		"res://asset/images/zed/zed_tank_skin.png"
	]
	
	for path in paths:
		print("\nChecking: " + path)
		var img = Image.load_from_file(path)
		if not img:
			print("  FAILED TO LOAD")
			continue
		var fw = 46 if path.contains("tank") else 32
		var fh = 46 if path.contains("tank") else 32
		var cols = img.get_width() / fw
		var rows = img.get_height() / fh
		print("  Size: %dx%d -> cols=%d, rows=%d (fw=%d, fh=%d)" % [img.get_width(), img.get_height(), cols, rows, fw, fh])
		
		# For row 0 (Idle) and row 1 (Run down), check top-half pixels (y: 0..15) vs bottom-half pixels (y: 16..31)
		for r in range(min(rows, 6)):
			var top_pixels = 0
			var bot_pixels = 0
			var min_y = 999
			var max_y = -1
			for c in range(cols):
				for y in range(fh):
					for x in range(fw):
						var a = img.get_pixel((c * fw) + x, (r * fh) + y).a
						if a > 0.1:
							if y < min_y: min_y = y
							if y > max_y: max_y = y
							if y < fh / 2:
								top_pixels += 1
							else:
								bot_pixels += 1
			print("  Row %d: min_y=%2d, max_y=%2d, top_half=%4d, bot_half=%4d" % [r, min_y, max_y, top_pixels, bot_pixels])
	quit(0)
