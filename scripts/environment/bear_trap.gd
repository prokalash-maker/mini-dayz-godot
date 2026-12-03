extends Node2D

class_name BearTrap

## BearTrap: Authentic placeable bear trap from Mini DayZ.
## Sits armed on the ground. When stepped on by zombies, animals, or survivors,
## snaps shut with metal sound, deals 75 damage, and pins the victim for 4 seconds.
## Can be picked up / reset when snapped shut.

enum TrapState {
	ARMED,
	TRIGGERED
}

@export var damage: float = 75.0
@export var pin_duration: float = 4.0

var current_state: TrapState = TrapState.ARMED
var _player_in_range: CharacterBody2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var trigger_area: Area2D = $TriggerArea
@onready var interaction_area: Area2D = $InteractionArea
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

const TEX_ARMED := preload("res://asset/images/beartrap_deployed-sheet0.png")
const TEX_TRIGGERED := preload("res://asset/images/beartrap-sheet0.png")
const SFX_SNAP := preload("res://asset/media/action/trap_bear_0.ogg")

func _ready() -> void:
	add_to_group("traps")
	_update_visual()
	
	if trigger_area:
		trigger_area.body_entered.connect(_on_trigger_body_entered)
	if interaction_area:
		interaction_area.body_entered.connect(_on_interaction_body_entered)
		interaction_area.body_exited.connect(_on_interaction_body_exited)

func _update_visual() -> void:
	if sprite:
		sprite.texture = TEX_ARMED if current_state == TrapState.ARMED else TEX_TRIGGERED

func _on_trigger_body_entered(body: Node2D) -> void:
	if current_state != TrapState.ARMED:
		return
	if not is_instance_valid(body) or body == self:
		return
		
	# Check if victim is a character
	if body.is_in_group("ai") or body.is_in_group("zombies") or body.is_in_group("animals") or body.is_in_group("player"):
		_snap(body)

func _snap(victim: Node2D) -> void:
	current_state = TrapState.TRIGGERED
	_update_visual()
	
	# Play snap audio
	if audio_player and SFX_SNAP:
		audio_player.stream = SFX_SNAP
		audio_player.play()
	
	# Emit event
	EventBus.noise_emitted.emit(global_position, 280.0, "trap_snap")
	
	# Damage & Root victim
	if victim.has_method("take_damage"):
		victim.take_damage(damage, self)
	elif victim.is_in_group("player") and PlayerStatus:
		PlayerStatus.health = maxf(0.0, PlayerStatus.health - 35.0)
		PlayerStatus.is_bleeding = true
		
	# Root / stun victim in place
	if victim.has_method("apply_stun"):
		victim.apply_stun(pin_duration)
	elif "velocity" in victim:
		victim.velocity = Vector2.ZERO

func _on_interaction_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is CharacterBody2D:
		_player_in_range = body

func _on_interaction_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_player_in_range) and current_state == TrapState.TRIGGERED:
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and event.keycode == KEY_E):
			pickup(_player_in_range)

func pickup(player: CharacterBody2D) -> void:
	if not is_instance_valid(player) or not "inventory" in player:
		return
	var item: Item = ItemCreator.create_item_from_id(44) # Bear Trap
	if item:
		var ok: bool = player.inventory.put_to_inventory(item, false)
		if ok:
			EventBus.item_picked_up.emit(item)
			queue_free()
		else:
			item.queue_free()
