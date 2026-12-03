extends SceneTree

func _init() -> void:
	var f = FileAccess.open("c:/Users/user/Downloads/mini dayz/ground_out.txt", FileAccess.WRITE)
	var scene = load("res://environment/ground.tscn").instantiate()
	for child in scene.get_children():
		var ys = child.y_sort_enabled if "y_sort_enabled" in child else "N/A"
		f.store_line("Child: %s, Type: %s, z_index: %d, y_sort: %s, z_as_rel: %s" % [child.name, child.get_class(), child.z_index, str(ys), str(child.z_as_relative)])
	f.close()
	quit(0)
