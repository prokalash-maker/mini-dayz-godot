extends SceneTree

func _init() -> void:
	print("--- INSPECTING ALL ZED TEXTURES ---")
	var dir = DirAccess.open("res://asset/images/zed")
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if file_name.ends_with(".png"):
				var path = "res://asset/images/zed/" + file_name
				var tex = load(path) as Texture2D
				if tex:
					var w = tex.get_width()
					var h = tex.get_height()
					print("%-24s: %dx%d (cols=%d, rows=%d)" % [file_name, w, h, w/32, h/32])
			file_name = dir.get_next()
	quit(0)
