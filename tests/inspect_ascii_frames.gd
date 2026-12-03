extends SceneTree

func _init() -> void:
	print("--- ASCII ART OF BANDIT & FAST ZED ---")
	var b_img = Image.load_from_file("res://asset/images/character/bandit_skin.png")
	_print_frame(b_img, 0, 0, 32, 32, "Bandit Frame 0 (Idle Down)")
	_print_frame(b_img, 0, 1, 32, 32, "Bandit Frame 4 (Run Down, Frame 0)")
	
	var f_img = Image.load_from_file("res://asset/images/zed/zed_fast_skin1.png")
	_print_frame(f_img, 0, 0, 32, 32, "Fast Zed Frame 0 (Idle Down)")
	_print_frame(f_img, 0, 1, 32, 32, "Fast Zed Frame 4 (Run Down, Frame 0)")
	quit(0)

func _print_frame(img: Image, col: int, row: int, fw: int, fh: int, title: String) -> void:
	print("\n=== " + title + " ===")
	for y in range(0, fh, 2):
		var line = ""
		for x in range(fw):
			var a = img.get_pixel((col * fw) + x, (row * fh) + y).a
			if a > 0.5:
				line += "#"
			elif a > 0.1:
				line += "."
			else:
				line += " "
		print(line)
