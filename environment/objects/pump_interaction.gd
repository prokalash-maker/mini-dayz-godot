class_name PumpInteraction
extends InteractionArea


func _on_interact() -> void:
	if PlayerStatus:
		PlayerStatus.thirst = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.thirst + 35.0)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_DRINK_CANTEEN)
	EventBus.status_message_announced.emit("Drank fresh clean water from village pump (+35 Thirst).")
