class_name SearchableInteraction
extends InteractionArea


func _ready() -> void:
	one_shot = true

func can_interact() -> bool:
	var vehicle := (owner if owner is Vehicle else get_parent()) as Vehicle
	if vehicle and vehicle.is_opened():
		return false
	return super.can_interact()

func _on_interact() -> void:
	var vehicle := (owner if owner is Vehicle else get_parent()) as Vehicle
	if vehicle and not vehicle.is_opened():
		vehicle.open()
		if has_node("/root/AudioManager"):
			AudioManager.play_car_door(true, vehicle.global_position)
		if LootSystem.instance:
			var parent: Node2D = null
			var tree := vehicle.get_tree()
			if tree:
				var items_group := tree.get_first_node_in_group("items_container")
				if items_group is Node2D:
					parent = items_group
				elif tree.current_scene and tree.current_scene.has_node("Entities/Items"):
					parent = tree.current_scene.get_node("Entities/Items") as Node2D
			if not parent:
				parent = vehicle.get_parent() as Node2D
			if not parent:
				parent = vehicle
			var spawned := LootSystem.instance.populate_container(vehicle, LootTables.LootCategory.CAR_TRUNK, parent)
			if spawned.is_empty():
				EventBus.interaction_prompt_updated.emit("The trunk is empty.")
			else:
				EventBus.interaction_prompt_updated.emit("Found loot in vehicle trunk!")
