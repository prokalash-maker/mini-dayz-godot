class_name BoatInteraction
extends InteractionArea

func _on_interact() -> void:
	if owner and owner.has_method("interact_with_boat"):
		owner.interact_with_boat()
