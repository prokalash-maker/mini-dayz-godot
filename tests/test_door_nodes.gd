extends SceneTree

func _init() -> void:
	var building_scene: PackedScene = load("res://environment/building/village_red.tscn")
	var building = building_scene.instantiate()
	root.add_child(building)
	var door = building.get_node("Door")
	door._ready()
	var inter_area = door.get_node("InteractionArea")
	print("inter_area connections: ", inter_area.interaction_inputted.get_connections().size())
	print("door is_opened before: ", door.is_opened)
	inter_area.interact()
	print("door is_opened after: ", door.is_opened)
	quit(0)
