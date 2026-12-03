extends Node2D

class_name FuelTank

## FuelTank: Gas station cistern from Mini DayZ.
## Interacting with [E] allows survivors to fill empty gasoline canisters with fuel.

var _player_in_range: CharacterBody2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

func _ready() -> void:
	add_to_group("fuel_tanks")
	add_to_group("interactive_stations")
	if interaction_area:
		interaction_area.body_entered.connect(_on_player_entered)
		interaction_area.body_exited.connect(_on_player_exited)

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is CharacterBody2D:
		_player_in_range = body

func _on_player_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_player_in_range):
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and event.keycode == KEY_E):
			use_fuel_tank(_player_in_range)

func use_fuel_tank(player: CharacterBody2D) -> void:
	if not is_instance_valid(player) or not "inventory" in player:
		return
		
	var found_canister: Item = null
	if is_instance_valid(player.inventory):
		for slot in player.inventory.equipment_slots:
			if is_instance_valid(slot) and slot is Gear:
				for sub in slot.slots:
					if is_instance_valid(sub) and sub.get_item_id() == 31: # Gasoline
						found_canister = sub
						break
	
	if is_instance_valid(found_canister):
		# If it's a number item or canister, top it off
		if found_canister is NumberItem:
			found_canister.number = 100
		EventBus.noise_emitted.emit(global_position, 140.0, "fuel_pump")
	else:
		EventBus.noise_emitted.emit(global_position, 60.0, "tank_tap")
