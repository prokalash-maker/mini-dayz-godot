extends Node

func _ready() -> void:
	print("--- CHECKING WEAPON AMMO COMPATIBILITY FOR ALL WEAPONS ---")
	var weapons := [
		# Main weapons
		165, 166, 167, 168, 169, 170, 171, 172, 173, 174, 175, 176,
		177, 178, 179, 180, 181, 182, 183, 184, 185, 186, 187, 188, 189,
		# Pistols
		190, 191, 192, 193, 194, 195, 196, 197, 198, 199, 200, 201
	]
	
	for w_id in weapons:
		var w_item: Item = ItemCreator.create_item_from_id(w_id)
		if not (w_item is RangedWeapon):
			print("WARNING: %d is not RangedWeapon" % w_id)
			continue
		var rw := w_item as RangedWeapon
		var res: RangedWeaponResource = rw.get_resource()
		var ammo_types = res.ammo_type
		
		# Check for each ammo_type in ammo_types, create the ammo item and check its get_item_id()
		for a_id in ammo_types:
			var ammo_item: Item = ItemCreator.create_item_from_id(a_id)
			if ammo_item == null:
				print("ERROR: Weapon %s (ID %d) expects Ammo ID %d, but ItemCreator cannot create it!" % [rw.get_item_name(), w_id, a_id])
			else:
				var actual_id := ammo_item.get_item_id()
				if actual_id != a_id:
					print("MISMATCH: Weapon %s (ID %d) expects Ammo ID %d, but Ammo item returns get_item_id() = %d!" % [rw.get_item_name(), w_id, a_id, actual_id])
				else:
					pass
				ammo_item.queue_free()
		w_item.queue_free()
		
	print("Done checking all weapons!")
	get_tree().quit(0)
