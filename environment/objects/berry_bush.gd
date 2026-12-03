@tool
class_name BerryBush
extends Node2D

@export var is_harvested: bool = false
@onready var sprite: Sprite2D = get_node_or_null("Sprite")
@onready var interaction_area: InteractionArea = get_node_or_null("InteractionArea")

const BERRY_IDS := [64, 65, 66] # bilberry, cranberry, cloudberry

func _ready() -> void:
	_update_appearance()

func harvest() -> void:
	if is_harvested:
		return
	is_harvested = true
	_update_appearance()
	if interaction_area:
		interaction_area.enabled = false
		
	var search_sfx := load("res://asset/media/action/bushsearch.ogg") as AudioStream
	if search_sfx and is_instance_valid(AudioManager):
		AudioManager.play_2d(search_sfx, global_position)
		
	var drop_parent := get_parent()
	if drop_parent:
		var berry_id: int = BERRY_IDS[randi() % BERRY_IDS.size()]
		var count := randi_range(1, 3)
		var drop_pos := global_position + Vector2(randf_range(-10.0, 10.0), randf_range(5.0, 12.0))
		if LootSystem and LootSystem.instance:
			LootSystem.instance.spawn_item(berry_id, drop_pos, drop_parent, count)
		else:
			var item := ItemCreator.create_item_from_id(berry_id)
			if item:
				if item is NumberItem:
					item.number = count
				drop_parent.add_child(item)
				item.global_position = drop_pos

func _update_appearance() -> void:
	if is_instance_valid(sprite):
		sprite.frame = 1 if is_harvested else 0
