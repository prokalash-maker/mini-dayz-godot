extends Node2D

class_name GardenPlot

## GardenPlot: Growing vegetable garden in Mini DayZ.
## Progresses from Sprout -> Growing -> Ripe vegetables.
## Interacting with ripe crop gives fresh vegetables and survival score.

enum CropType {
	TOMATO,
	PEPPER,
	SQUASH
}

@export var crop_type: CropType = CropType.TOMATO
@export var grow_time: float = 60.0 # 1 minute to ripe

var current_age: float = 0.0
var is_ripe: bool = false
var is_harvested: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea

const TEX_TOMATO := preload("res://asset/images/environment/plant_tomato.png")
const TEX_PEPPER := preload("res://asset/images/environment/plant_pepper.png")
const TEX_SQUASH := preload("res://asset/images/environment/plant_squash.png")

func _ready() -> void:
	add_to_group("gardens")
	_update_crop_visual()
	if interaction_area:
		interaction_area.body_entered.connect(_on_player_entered)
		interaction_area.body_exited.connect(_on_player_exited)

func setup_crop(type: CropType) -> void:
	crop_type = type
	_update_crop_visual()

func _update_crop_visual() -> void:
	if not sprite:
		return
	match crop_type:
		CropType.TOMATO:
			sprite.texture = TEX_TOMATO
		CropType.PEPPER:
			sprite.texture = TEX_PEPPER
		CropType.SQUASH:
			sprite.texture = TEX_SQUASH
			
	# Scale with growth stage
	var stage := clampf(current_age / grow_time, 0.35, 1.0)
	sprite.scale = Vector2(stage, stage)
	if not is_ripe and current_age >= grow_time:
		is_ripe = true
		sprite.scale = Vector2(1.0, 1.0)

func _process(delta: float) -> void:
	if is_harvested or is_ripe:
		return
		
	current_age += delta
	_update_crop_visual()

func harvest(player: CharacterBody2D) -> Item:
	if not is_ripe or is_harvested:
		return null
	is_harvested = true
	
	# Determine yield item
	var yield_id := 63 # Tomato
	match crop_type:
		CropType.TOMATO:
			yield_id = 63 # tomato
		CropType.PEPPER:
			yield_id = 61 # bell_pepper
		CropType.SQUASH:
			yield_id = 62 # zucchini
			
	var crop_item := ItemCreator.create_item_from_id(yield_id)
	if is_instance_valid(player) and "inventory" in player:
		if is_instance_valid(crop_item):
			if not player.inventory.put_to_inventory(crop_item, false):
				crop_item.global_position = global_position
				get_parent().add_child.call_deferred(crop_item)
			player.inventory.update_inventory_ui()
			
	if has_node("/root/PerkManager"):
		PerkManager.add_score(25)
	if has_node("/root/AudioManager"):
		AudioManager.play_consume("food_crunchy")
		
	queue_free()
	return crop_item

func _on_player_entered(body: Node2D) -> void:
	if is_instance_valid(body) and body.is_in_group("player") and is_ripe:
		EventBus.interaction_prompt_updated.emit("[E] Harvest Fresh Crops")

func _on_player_exited(body: Node2D) -> void:
	if is_instance_valid(body) and body.is_in_group("player"):
		EventBus.interaction_prompt_updated.emit("")
