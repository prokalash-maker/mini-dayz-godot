extends Node2D

class_name WaterPump

## WaterPump: Village water well / pump from Mini DayZ.
## Interacting with [E] allows survivors to drink fresh clean water to quench thirst,
## or refill empty canteens and water bottles in their inventory.

var _player_in_range: CharacterBody2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

const SFX_DRINK := preload("res://asset/media/action/drinksoda_0.ogg")

func _ready() -> void:
	add_to_group("water_pumps")
	add_to_group("interactive_stations")
	if interaction_area:
		interaction_area.body_entered.connect(_on_player_entered)
		interaction_area.body_exited.connect(_on_player_exited)

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is CharacterBody2D:
		_player_in_range = body
		var btn: String = PlatformManager.get_action_prompt("interact") if is_instance_valid(PlatformManager) else "[E]"
		EventBus.interaction_prompt_updated.emit("%s Drink / Refill Water at Pump" % btn)

func _on_player_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		EventBus.interaction_prompt_updated.emit("")

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_player_in_range):
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and event.keycode == KEY_E):
			use_pump(_player_in_range)
			get_viewport().set_input_as_handled()

func use_pump(player: CharacterBody2D) -> void:
	if not is_instance_valid(player):
		return
		
	# Play water drink audio
	if audio_player and SFX_DRINK:
		audio_player.stream = SFX_DRINK
		audio_player.play()
	
	# Quench player thirst
	if PlayerStatus:
		PlayerStatus.thirst = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.thirst + 45.0)
	
	# Refill any bottles / canteens in inventory if present
	var refilled := false
	if "inventory" in player and is_instance_valid(player.inventory):
		for slot in player.inventory.equipment_slots:
			if is_instance_valid(slot) and slot is Gear:
				for sub in slot.slots:
					if is_instance_valid(sub) and (sub.get_item_id() == 82 or sub.get_item_id() == 83):
						refilled = true
						break
	
	if refilled:
		EventBus.noise_emitted.emit(global_position, 120.0, "pump_refill")
		EventBus.status_message_announced.emit("Drank water & refilled your water container (+45 Thirst).")
	else:
		EventBus.noise_emitted.emit(global_position, 120.0, "pump_drink")
		EventBus.status_message_announced.emit("Drank fresh clean water from pump (+45 Thirst).")
