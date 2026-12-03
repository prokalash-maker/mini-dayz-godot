extends Node

func _ready() -> void:
	print("--- TESTING ammo.duplicate() IN GODOT 4 ---")
	var ammo: NumberItem = ItemCreator.create_item_from_id(0) as NumberItem
	ammo.number = 30
	print("Original ammo: script=%s, global_id=%d, resource=%s, number=%d" % [
		ammo.get_script(), ammo.global_id, ammo.resource, ammo.number
	])
	
	var dup = ammo.duplicate()
	print("Duplicated ammo: script=%s, global_id=%d, resource=%s, number=%d" % [
		dup.get_script(), dup.get("global_id"), dup.get("resource"), dup.get("number")
	])
	
	var ak: MainWeapon = ItemCreator.create_item_from_id(167) as MainWeapon
	print("AK before reload: round count=%d, round=%s" % [ak.get_round_count(), ak.round])
	ak.reload(ammo)
	print("AK after reload: round count=%d, round=%s" % [ak.get_round_count(), ak.round])
	if ak.round:
		print("AK round details: script=%s, global_id=%d, resource=%s, number=%d" % [
			ak.round.get_script(), ak.round.global_id, ak.round.resource, ak.round.number
		])
		
	ammo.queue_free()
	ak.queue_free()
	get_tree().quit(0)
