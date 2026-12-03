extends Node2D

class_name PlaneCrash

## PlaneCrash: Crashed airliner easter egg site from Mini DayZ.
## Wreckage surrounded by luggage containers and scattered supplies.

@onready var interaction_area: Area2D = $InteractionArea
@onready var static_body: StaticBody2D = $StaticBody2D

var is_looted: bool = false
var _player_in_range: CharacterBody2D = null

func _ready() -> void:
	add_to_group("secret_locations")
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
	if is_instance_valid(_player_in_range) and not is_looted:
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and event.keycode == KEY_E):
			loot_crash(_player_in_range)

func loot_crash(player: CharacterBody2D) -> void:
	if is_looted or not is_instance_valid(player):
		return
	is_looted = true
	
	# Loot table: Mountain backpack (120), MRE ration (78), Saline bag (80), Canteen (83), Flare (27)
	var crash_ids := [120, 78, 80, 83, 27, 26]
	var selected_id: int = crash_ids.pick_random()
	
	var reward: Item = ItemCreator.create_item_from_id(selected_id)
	if reward and "inventory" in player and is_instance_valid(player.inventory):
		var ok: bool = player.inventory.put_to_inventory(reward, false)
		if ok:
			EventBus.item_picked_up.emit(reward)
		else:
			reward.global_position = global_position + Vector2(0, 36)
			get_parent().add_child(reward)
			
	EventBus.noise_emitted.emit(global_position, 160.0, "luggage_open")
