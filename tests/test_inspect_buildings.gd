extends Node

func _ready() -> void:
	print("--- DETAILED INSPECTION OF ALL BUILDINGS ---")
	var dir := DirAccess.open("res://environment/building")
	dir.list_dir_begin()
	var fname := dir.get_next()
	
	while fname != "":
		if fname.ends_with(".tscn") and fname != "door.tscn" and fname != "door_double.tscn" and fname != "buliding.tscn":
			var path := "res://environment/building/" + fname
			var scene := load(path) as PackedScene
			if scene != null:
				var inst := scene.instantiate()
				if inst is Building:
					var outside: Sprite2D = inst.get_node_or_null("%Outside")
					var inside: Sprite2D = inst.get_node_or_null("%Inside")
					var interior_area: Area2D = inst.get_node_or_null("%InteriorArea")
					
					var area_info := "NO AREA"
					if interior_area:
						var shapes := []
						for child in interior_area.get_children():
							if child is CollisionShape2D and child.shape != null:
								shapes.append(str(child.shape.get_class()) + " pos:" + str(child.position))
							elif child is CollisionPolygon2D:
								shapes.append("Polygon pts:" + str(child.polygon.size()))
						area_info = ", ".join(shapes)
					
					print("%s | OutPos: %s | InPos: %s | Area: %s" % [
						fname,
						str(outside.position) if outside else "NONE",
						str(inside.position) if inside else "NONE",
						area_info
					])
				inst.queue_free()
		fname = dir.get_next()
	get_tree().quit(0)
