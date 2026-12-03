extends Node

func _ready() -> void:
	print("--- CHECKING INSIDE VS OUTSIDE RENDER ORDER ---")
	var dir := DirAccess.open("res://environment/building")
	dir.list_dir_begin()
	var fname := dir.get_next()
	var bugged := []
	
	while fname != "":
		if fname.ends_with(".tscn") and fname != "door.tscn" and fname != "door_double.tscn" and fname != "buliding.tscn":
			var path := "res://environment/building/" + fname
			var scene := load(path) as PackedScene
			if scene != null:
				var inst := scene.instantiate()
				if inst is Building:
					var outside: Sprite2D = inst.get_node_or_null("%Outside")
					var inside: Sprite2D = inst.get_node_or_null("%Inside")
					if outside and inside:
						# If Building.y_sort_enabled is true, children are sorted by global_position.y or position.y
						# If inside.position.y > outside.position.y, inside is drawn AFTER outside (on top of outside!)
						if inside.position.y > outside.position.y:
							bugged.append("%s: Inside.y (%f) > Outside.y (%f)" % [fname, inside.position.y, outside.position.y])
						elif inside.z_index > outside.z_index:
							bugged.append("%s: Inside.z_index (%d) > Outside.z_index (%d)" % [fname, inside.z_index, outside.z_index])
				inst.queue_free()
		fname = dir.get_next()
	
	print("Bugged buildings where Inside is drawn over Outside:")
	for b in bugged:
		print("  -> ", b)
	print("Total bugged buildings: ", bugged.size())
	get_tree().quit(0)
