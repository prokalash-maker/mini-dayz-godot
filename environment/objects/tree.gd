@tool
class_name ChoppableTree
extends Node2D


@export
var chops_to_fell: int = 5

var _felled: bool = false
var _hp: int


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_hp = chops_to_fell
	_update_frame()


func chop(power: int = 1) -> void:
	if _felled:
		return
	_hp = maxi(_hp - power, 0)
	
	if is_instance_valid(AudioManager):
		var chop_idx := randi_range(1, 4)
		var sfx := load("res://asset/media/action/chop_%d.ogg" % chop_idx) as AudioStream
		if sfx:
			AudioManager.play_2d(sfx, global_position)
			
	if _hp == 0:
		_fell()


func is_felled() -> bool:
	return _felled


func _fell() -> void:
	_felled = true
	_update_frame()

	if is_instance_valid(AudioManager):
		var fall_sfx := load("res://asset/media/environment/treefall_%d.ogg" % randi_range(1, 2)) as AudioStream
		if fall_sfx:
			AudioManager.play_2d(fall_sfx, global_position)

	# Felled trunk becomes passable
	var shape := get_node_or_null("Trunk/TrunkShape") as CollisionShape2D
	if shape:
		shape.set_deferred("disabled", true)
	
	# Drop wood resources upon felling
	var drop_parent: Node = get_parent()
	if drop_parent:
		var drop_pos := global_position + Vector2(randf_range(-16.0, 16.0), randf_range(-8.0, 8.0))
		var sticks_count := randi_range(2, 4)
		var piles_count := randi_range(1, 2)
		if LootSystem and LootSystem.instance:
			LootSystem.instance.spawn_item(14, drop_pos, drop_parent, sticks_count) # 14: wood_sticks
			LootSystem.instance.spawn_item(15, drop_pos + Vector2(12.0, 6.0), drop_parent, piles_count) # 15: wood_piles
			if randf() < 0.35:
				LootSystem.instance.spawn_item(13, drop_pos + Vector2(-10.0, 8.0), drop_parent, 1) # 13: ashwood_stick
		else:
			var sticks = ItemCreator.create_item_from_id(14)
			if sticks:
				if sticks is NumberItem:
					sticks.number = sticks_count
				drop_parent.add_child(sticks)
				sticks.global_position = drop_pos
			var piles = ItemCreator.create_item_from_id(15)
			if piles:
				if piles is NumberItem:
					piles.number = piles_count
				drop_parent.add_child(piles)
				piles.global_position = drop_pos + Vector2(12.0, 6.0)
			if randf() < 0.35:
				var ash = ItemCreator.create_item_from_id(13)
				if ash:
					drop_parent.add_child(ash)
					ash.global_position = drop_pos + Vector2(-10.0, 8.0)


func _update_frame() -> void:
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if sprite:
		sprite.frame = 1 if _felled else 0
