extends SceneTree

func _init() -> void:
	print("--- INSPECTING ANIMAL ROWS ---")
	var wolf = Image.load_from_file("res://asset/images/animal/wolf_skin.png")
	print("WOLF (11 rows of 32x32):")
	for r in range(11):
		var p = 0
		for c in range(4):
			for y in range(32):
				for x in range(32):
					if wolf.get_pixel((c*32)+x, (r*32)+y).a > 0.05: p += 1
		print("  Row %2d: pixels=%d" % [r, p])
		
	var deer = Image.load_from_file("res://asset/images/animal/deer_skin.png")
	print("DEER (6 rows of 43x43):")
	for r in range(6):
		var p = 0
		for c in range(4):
			for y in range(43):
				for x in range(43):
					if deer.get_pixel((c*43)+x, (r*43)+y).a > 0.05: p += 1
		print("  Row %2d: pixels=%d" % [r, p])
		
	var rabbit = Image.load_from_file("res://asset/images/animal/rabbit_skin.png")
	print("RABBIT (5 rows of 21x21):")
	for r in range(5):
		var p = 0
		for c in range(4):
			for y in range(21):
				for x in range(21):
					if rabbit.get_pixel((c*21)+x, (r*21)+y).a > 0.05: p += 1
		print("  Row %2d: pixels=%d" % [r, p])
	quit(0)
