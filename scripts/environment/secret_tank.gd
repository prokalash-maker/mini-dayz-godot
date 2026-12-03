extends Node2D

class_name SecretTank

## SecretTank: Abandoned military T-72 tank easter egg from Mini DayZ.
## Found in secluded clearings. Contains high-tier military crate and rare loot.

@onready var sprite: Sprite2D = $Sprite2D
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
			loot_tank(_player_in_range)

func loot_tank(player: CharacterBody2D) -> void:
	if is_looted or not is_instance_valid(player):
		return
	is_looted = true
	
	# Reward elite military equipment: SVD (187), VSS (189), Soviet Vest (142), NVG (132), Morphine (26)
	var military_ids: Array[int] = [187, 189, 142, 132, 26]
	var selected_id: int = military_ids.pick_random()
	
	var reward: Item = ItemCreator.create_item_from_id(selected_id)
	if reward and "inventory" in player and is_instance_valid(player.inventory):
		var ok: bool = player.inventory.put_to_inventory(reward, false)
		if ok:
			EventBus.item_picked_up.emit(reward)
		else:
			reward.global_position = global_position + Vector2(0, 36)
			get_parent().add_child(reward)
			
	EventBus.noise_emitted.emit(global_position, 180.0, "tank_crate_open")
