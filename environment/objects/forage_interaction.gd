class_name ForageInteraction
extends InteractionArea

func _on_interact() -> void:
	if owner and owner.has_method("harvest"):
		owner.harvest()
