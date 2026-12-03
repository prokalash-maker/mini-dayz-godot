extends SceneTree

func _init() -> void:
	print("--- INSPECTING ANIMAL TEXTURES ---")
	var animals = {
		"deer": "res://asset/images/animal/deer_skin.png",
		"rabbit": "res://asset/images/animal/rabbit_skin.png",
		"wolf": "res://asset/images/animal/wolf_skin.png"
	}
	for name in animals:
		var path = animals[name]
		var img = Image.load_from_file(path)
		print("%s size: %dx%d" % [name, img.get_width(), img.get_height()])
	quit(0)
