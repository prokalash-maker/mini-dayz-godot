extends Node2D

class_name HeliCrash

## HeliCrash: Crashed military Mi-8 transport helicopter.
## Features burning wreckage, smoke, military zombie guards, and an elite military crate.

@export var is_looted: bool = false
@onready var sprite: Sprite2D = $Sprite2D
@onready var smoke_particles: CPUParticles2D = $SmokeParticles
@onready var fire_particles: CPUParticles2D = $FireParticles
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

const HELI_TEX := preload("res://asset/images/environment/heli_crash-sheet0.png")
const SOUND_FIRE := preload("res://asset/media/environment/fireplace_loop.ogg")

func _ready() -> void:
	add_to_group("heli_crashes")
	add_to_group("world_events")
	if sprite:
		sprite.texture = HELI_TEX
	if audio_player:
		audio_player.stream = SOUND_FIRE
		audio_player.play()
	if smoke_particles:
		smoke_particles.emitting = true
	if fire_particles:
		fire_particles.emitting = true
	_spawn_guards_and_loot()

func _spawn_guards_and_loot() -> void:
	# Spawn 2-3 armored military zombies around wreckage
	var spawner := get_tree().get_first_node_in_group("ai_spawner") as AISpawner
	if is_instance_valid(spawner):
		for i in range(randi_range(2, 3)):
			var offset := Vector2(randf_range(-90, 90), randf_range(-60, 60))
			var z := spawner.spawn_zombie(global_position + offset, 0) # Normal/Armored
			if is_instance_valid(z):
				z.entity_name = "Military Zombie"
				z.max_health = 120.0
				z.health = 120.0

func search_crate(player: CharacterBody2D) -> Array[Item]:
	if is_looted:
		return []
	is_looted = true
	var elite_loot_ids := [176, 175, 173, 187, 36, 150] # M4, L85, FN CAL, SVD, ACOG, Mountain Backpack
	var reward_id: int = elite_loot_ids.pick_random()
	var reward_item := ItemCreator.create_item_from_id(reward_id)
	if is_instance_valid(player) and "inventory" in player:
		if is_instance_valid(reward_item):
			if not player.inventory.put_to_inventory(reward_item, false):
				reward_item.global_position = global_position + Vector2(0, 40)
				get_parent().add_child.call_deferred(reward_item)
			player.inventory.update_inventory_ui()
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_GEAR_PICK)
	return [reward_item]
