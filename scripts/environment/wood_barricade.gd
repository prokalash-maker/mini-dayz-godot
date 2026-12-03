extends StaticBody2D

class_name WoodBarricade

## WoodBarricade: Deployable wooden fortification and door reinforcement.
## Blocks zombies and pathfinding, absorbs 150 HP damage before shattering.
## Dismantling recovers wooden planks.

@export var max_health: float = 150.0
@export var current_health: float = 150.0
@export var is_deployed_by_player: bool = true

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

const WOOD_CHIP_TEX := preload("res://asset/images/effect/eff_barricade_piece-sheet0.png")
const DESTROY_SFX_1 := preload("res://asset/media/effect/fence_destroy_1.ogg")
const DESTROY_SFX_2 := preload("res://asset/media/effect/fence_destroy_2.ogg")

var _player_in_range: CharacterBody2D = null

func _ready() -> void:
	add_to_group("barricades")
	current_health = max_health
	collision_layer = 1 | 2 # World geometry + entity obstacle
	collision_mask = 0
	
	if interaction_area:
		interaction_area.body_entered.connect(func(b): if b.is_in_group("player"): _player_in_range = b; _update_prompt())
		interaction_area.body_exited.connect(func(b): if b == _player_in_range: _player_in_range = null; EventBus.interaction_prompt_updated.emit(""))

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_player_in_range):
		return
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		dismantle(_player_in_range)

func _update_prompt() -> void:
	if is_instance_valid(_player_in_range):
		EventBus.interaction_prompt_updated.emit("[E] Dismantle Barricade (HP: %d/%d)" % [int(current_health), int(max_health)])

func take_damage(amount: float, _attacker: Node = null) -> void:
	current_health -= amount
	_spawn_wood_chips(3)
	
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(DESTROY_SFX_1)
		
	if current_health <= 0.0:
		shatter()
	else:
		_update_prompt()

func dismantle(p: CharacterBody2D) -> void:
	if has_node("/root/AudioManager"):
		var wood_sfx := load("res://asset/media/action/wood_1.ogg") as AudioStream
		if wood_sfx:
			AudioManager.play_ui(wood_sfx)
			
	# Return 1x Wood Pile to ground
	var items_container := get_parent()
	ItemCreator.create_and_spawn_item(15, global_position, items_container, 1)
	EventBus.status_message_announced.emit("Dismantled barricade and recovered wooden planks.")
	EventBus.interaction_prompt_updated.emit("")
	queue_free()

func shatter() -> void:
	_spawn_wood_chips(8)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(DESTROY_SFX_2)
	EventBus.noise_emitted.emit(global_position, 280.0, "barricade_destroyed")
	EventBus.status_message_announced.emit("Barricade smashed by infected!")
	queue_free()

func _spawn_wood_chips(count: int) -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	for i in range(count):
		var chip := Sprite2D.new()
		chip.texture = WOOD_CHIP_TEX
		chip.global_position = global_position + Vector2(randf_range(-12, 12), randf_range(-12, 12))
		chip.z_index = 2
		parent_node.add_child(chip)
		var tween := chip.create_tween()
		var target_offset := Vector2(randf_range(-25, 25), randf_range(-25, 25))
		tween.tween_property(chip, "position", chip.position + target_offset, 0.4).set_trans(Tween.TRANS_QUAD)
		tween.tween_interval(6.0)
		tween.tween_property(chip, "modulate:a", 0.0, 2.0)
		tween.tween_callback(chip.queue_free)
