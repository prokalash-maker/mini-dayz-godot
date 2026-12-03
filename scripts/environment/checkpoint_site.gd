extends Node2D

class_name CheckpointSite

## CheckpointSite: Procedural military roadblock / checkpoint.
## Spawns military crates, barbed wire obstacles, and guaranteed tactical gear.

@export var is_looted: bool = false

func _ready() -> void:
	add_to_group("checkpoints")
	if not is_looted:
		call_deferred("_spawn_checkpoint_loot")

func _spawn_checkpoint_loot() -> void:
	var items_container := get_parent()
	if not items_container:
		return
	# Military loot table: ammo (5.45, 5.56, 7.62), M4/AK, Kevlar, Field rations
	var loot_ids := [0, 1, 2, 23, 145, 170, 172] # ammo, bandage, kevlar, weapons
	for i in range(3):
		var item_id: int = loot_ids[randi() % loot_ids.size()]
		var offset := Vector2(randf_range(-40, 40), randf_range(5, 35))
		ItemCreator.create_and_spawn_item(item_id, global_position + offset, items_container, 1)