extends Node

class_name ItemCreator


const ItemScene := preload('res://item/item.tscn')


static func create_item_from_id(item_id: int) -> Item:
	if item_id in range(0, 85):
		return create_item(NumberItem, item_id)
	elif item_id in range(85, 95) or item_id == 202:
		return create_item(Craft, item_id)
	elif item_id in range(95, 151):
		return create_item(Gear, item_id)
	elif item_id in range(151, 162):
		return create_item(MeleeWeapon, item_id)
	elif item_id in range(162, 165):
		return create_item(Knife, item_id)
	elif item_id in range(165, 190):
		return create_item(MainWeapon, item_id)
	elif item_id in range(190, 202):
		return create_item(Pistol, item_id)
	push_error("Unknown item ID: %d" % item_id)
	return null

static func get_item_name_by_id(item_id: int) -> String:
	if item_id in range(0, 85):
		var res = NumberItem.RES_TABLE.get(item_id)
		return str(res.item_name) if res else "Item %d" % item_id
	elif item_id in range(85, 95) or item_id == 202:
		var res = Craft.RES_TABLE.get(item_id)
		return str(res.item_name) if res else "Craft %d" % item_id
	elif item_id in range(95, 151):
		var res = Gear.RES_TABLE.get(item_id)
		return str(res.item_name) if res else "Gear %d" % item_id
	elif item_id in range(151, 162):
		var res = MeleeWeapon.RES_TABLE.get(item_id)
		return str(res.item_name) if res else "Melee %d" % item_id
	elif item_id in range(162, 165):
		var res = Knife.RES_TABLE.get(item_id)
		return str(res.item_name) if res else "Knife %d" % item_id
	elif item_id in range(165, 190):
		var res = MainWeapon.RES_TABLE.get(item_id)
		return str(res.item_name) if res else "Weapon %d" % item_id
	elif item_id in range(190, 202):
		var res = Pistol.RES_TABLE.get(item_id)
		return str(res.item_name) if res else "Pistol %d" % item_id
	return "Item %d" % item_id

static func create_and_spawn_item(item_id: int, pos: Vector2, parent_container: Node = null, count: int = 1) -> Item:
	var item := create_item_from_id(item_id)
	if is_instance_valid(item):
		item.global_position = pos
		if item is NumberItem and count > 1:
			item.number = count
		if is_instance_valid(parent_container):
			parent_container.add_child(item)
	return item

static func create_item(item_script: GDScript, item_id: int) -> Item:
	var item := ItemScene.instantiate()
	item.set_script(item_script)
	item.global_id = item_id
	item.resource = item_script.get_item_resource(item_id)
	return item

static func create_random(item_script: GDScript) -> Item:
	var item := create_item(item_script, item_script.RES_TABLE.keys().pick_random())
	return item

static func create_equipment_random(type: PlayerInventory.EquipmentType) -> Item:
	match type:
		PlayerInventory.EquipmentType.MAIN_WEAPON:
			return create_random(MainWeapon)
		PlayerInventory.EquipmentType.PISTOL:
			return create_random(Pistol)
		PlayerInventory.EquipmentType.MELEE_WEAPON:
			return create_random([MeleeWeapon, Knife].pick_random())
		_:
			return create_gear_random(type)

static func create_gear_random(type: PlayerInventory.EquipmentType) -> Gear:
	var gear: Gear
	match type:
		PlayerInventory.EquipmentType.CLOTHES:
			gear = ItemCreator.create_item(Gear, randi_range(0, 16) + 95)
		PlayerInventory.EquipmentType.PANTS:
			gear = ItemCreator.create_item(Gear, randi_range(17, 23) + 95)
		PlayerInventory.EquipmentType.HELMET:
			gear = ItemCreator.create_item(Gear, randi_range(24, 41) + 95)
		PlayerInventory.EquipmentType.VEST:
			gear = ItemCreator.create_item(Gear, randi_range(42, 47) + 95)
		PlayerInventory.EquipmentType.BACKPACK:
			gear = ItemCreator.create_item(Gear, randi_range(48, 55) + 95)
		_:
			return null
	var slot_number := gear.get_resource().slot_number
	for i in range(slot_number):
		gear.slots[randi_range(0, slot_number - 1)] = create_slot_item_random()
	return gear

static func create_slot_item_random() -> Item:
	return create_random([NumberItem, Craft, Knife].pick_random())

static func create_slot_item_list(size := 1) -> Array[Item]:
	var list: Array[Item] = []
	for i in range(size):
		list.append(create_slot_item_random())
	return list

static func create_all(script: GDScript) -> Array[Item]:
	var items: Array[Item]
	for id in script.RES_TABLE.keys():
		items.append(create_item(script, id))
	return items
