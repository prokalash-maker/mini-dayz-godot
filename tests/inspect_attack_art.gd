extends SceneTree

func _init() -> void:
	print("--- ASCII ART OF ATTACK FRAMES ---")
	var zeds = [
		"res://asset/images/zed/zed_normal_skin1.png",
		"res://asset/images/zed/zed_fast_skin1.png",
		"res://asset/images/zed/zed_screamer.png",
		"res://asset/images/zed/zed_tank_skin.png"
	]
	for path in zeds:
		var fw = 46 if path.contains("tank") else 32
		var fh = 46 if path.contains("tank") else 32
		var img = Image.load_from_file(path)
		print("\n================== " + path + " ==================")
		for f in [20, 22, 24, 26]:
			var r = f / 4
			var c = f % 4
			print("\n--- Frame %d (Row %d, Col %d) ---" % [f, r, c])
			for y in range(0, fh, 2):
				var line = ""
				for x in range(fw):
					var a = img.get_pixel((c * fw) + x, (r * fh) + y).a
					if a > 0.5: line += "#"
					elif a > 0.1: line += "."
					else: line += " "
				print(line)
	quit(0)
