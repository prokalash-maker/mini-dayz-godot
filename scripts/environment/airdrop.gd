extends Node2D

class_name AirdropEntity

## AirdropEntity: Parachute supply crate dropped by cargo plane.
## Descends from sky, lands on ground, releases red signal smoke, and yields high-tier survival supplies.

@export var is_landed: bool = false
@export var is_looted: bool = false

var fall_speed: float = 85.0
var target_ground_y: float = 0.0

const PARACHUTE_TEX := preload("res://asset/images/environment/airdrop.png")
const BOX_TEX := preload("res://asset/images/environment/airdrop_box.png")

@onready var sprite: Sprite2D = $Sprite2D
@onready var smoke_particles: CPUParticles2D = $SmokeParticles

func _ready() -> void:
	add_to_group("airdrops")
	add_to_group("world_events")
	if not is_landed:
		target_ground_y = global_position.y
		global_position.y -= 450.0 # Start high in the sky
		if sprite:
			sprite.texture = PARACHUTE_TEX
		if smoke_particles:
			smoke_particles.emitting = false
	else:
		_land()

func _process(delta: float) -> void:
	if not is_landed:
		global_position.y += fall_speed * delta
		if global_position.y >= target_ground_y:
			global_position.y = target_ground_y
			_land()

func _land() -> void:
	is_landed = true
	if sprite:
		sprite.texture = BOX_TEX
		sprite.offset = Vector2(0, -12)
	if smoke_particles:
		smoke_particles.emitting = true
	EventBus.noise_emitted.emit(global_position, 800.0, "airdrop_land")

func claim_airdrop(player: CharacterBody2D) -> Array[Item]:
	if is_looted:
		return []
	is_looted = true
	if smoke_particles:
		smoke_particles.emitting = false
		
	var airdrop_loot := [176, 25, 26, 75, 91, 148] # M4 Carbine, Tetracycline, Morphine, MRE, Cleaning Kit, Hunter Backpack
	var reward_id: int = airdrop_loot.pick_random()
	var item := ItemCreator.create_item_from_id(reward_id)
	if is_instance_valid(player) and "inventory" in player:
		if is_instance_valid(item):
			if not player.inventory.put_to_inventory(item, false):
				item.global_position = global_position + Vector2(randf_range(-16, 16), 24)
				get_parent().add_child.call_deferred(item)
			player.inventory.update_inventory_ui()
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_GEAR_PICK)
	return [item]
