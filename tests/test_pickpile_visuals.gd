extends Node2D

func _ready() -> void:
	var pick_pile_scene = load("res://gui/pick_pile_item_ui.tscn")
	var test_ids = [23, 58, 95, 111, 147, 154, 163, 165, 171, 191, 202]
	for id in test_ids:
		var item = ItemCreator.create_item_from_id(id)
		if not item:
			continue
		var ui = pick_pile_scene.instantiate()
		add_child(ui)
		ui.update_item_ui(item)
		var tex: AtlasTexture = ui.icon.texture as AtlasTexture
		var atlas_name = tex.atlas.resource_path.get_file() if tex and tex.atlas else "null"
		var region = tex.region if tex else Rect2()
		print("ID %3d | %-20s | atlas: %-25s | region: %-20s | rot: %d" % [
			id, item.get_item_name(), atlas_name, str(region), int(ui.icon.rotation_degrees)
		])
	get_tree().quit(0)