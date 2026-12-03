extends Node2D

class_name PlayerInventory


signal equipment_changed
signal slot_item_changed


enum EquipmentType {
	PLAYER_SLOT,
	CLOTHES,
	PANTS,
	HELMET,
	VEST,
	BACKPACK,
	MAIN_WEAPON,
	PISTOL,
	MELEE_WEAPON,
	SIMPLE_ITEM
}


const EQUIPMENT_SLOT_NUMBER = 9
const WEPAON_OFFSET = 6


var target_item: Item
var equipment_slots: Array[Item]

func _init():
	equipment_slots.resize(EQUIPMENT_SLOT_NUMBER)
	var player_slot := Gear.create_player_slot()
	equipment_slots[0] = player_slot
	update_inventory_ui()

func put_to_inventory(item: Item, from_world: bool = true) -> bool:
	if not is_instance_valid(item):
		return false
	if item.is_equipment():
		var type := get_equipment_type(item)
		var item_in_slot := equipment_slots[type]
		var stored_items: Array[Item] = []
		if is_instance_valid(item_in_slot):
			if item_in_slot is Knife and put_to_inventory(item_in_slot, false):
				pass
			else:
				# Preserve contents of swapped gear
				if item_in_slot is Gear:
					for sub_item in item_in_slot.slots:
						if is_instance_valid(sub_item):
							stored_items.append(sub_item)
					item_in_slot.slots.fill(null)
				drop_item(type)
		equipment_slots[type] = item
		if from_world and is_instance_valid(item.get_parent()):
			item.get_parent().remove_child(item)
		equipment_changed.emit(type, item)
		slot_item_changed.emit(type, item)
		
		# Transfer previously stored items into newly available slots
		for sub_item in stored_items:
			if not put_to_inventory(sub_item, false):
				# Spill leftover items onto ground near player if inventory full
				if is_instance_valid(owner) and is_instance_valid(owner.get_parent()):
					sub_item.position = owner.global_position + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))
					owner.get_parent().call_deferred('add_child', sub_item)
		if from_world and is_inside_tree() and has_node("/root/AudioManager"):
			AudioManager.play_item_pickup(true, global_position)
		update_inventory_ui()
		return true
	else:
		var gears = get_gear_sort_by_durability()

		# 尝试进行堆叠
		if item is NumberItem:
			var inventory_items := find_stackable_items(item, gears)
			if not inventory_items.is_empty() and stack_item(item, inventory_items):
				if from_world:
					if is_instance_valid(item.get_parent()):
						item.get_parent().remove_child(item)
					item.queue_free()
				if from_world and is_inside_tree() and has_node("/root/AudioManager"):
					AudioManager.play_item_pickup(false, global_position)
				update_inventory_ui()
				return true

		# 需要放到背包空槽位上
		var success := put_to_slot(item, from_world, gears)
		if success:
			if from_world and is_inside_tree() and has_node("/root/AudioManager"):
				AudioManager.play_item_pickup(false, global_position)
			update_inventory_ui()
		return success

func get_gear_sort_by_durability() -> Array[Gear]:
	var gears: Array[Gear] = []
	for gear in equipment_slots.slice(0, WEPAON_OFFSET):
		if is_instance_valid(gear):
			gears.append(gear)
	gears.sort_custom(func(g1: Gear, g2: Gear) -> bool: return g1.durability > g2.durability)
	return gears

func find_stackable_items(item: NumberItem, gears: Array[Gear]) -> Array[NumberItem]:
	var inventory_items:Array[NumberItem] = []
	for gear in gears:
		var same_item := func(inventory_item):
			if is_instance_valid(inventory_item) and item.get_item_id() == inventory_item.get_item_id()\
			and inventory_item.number < inventory_item.get_resource().stack_limit:
				return inventory_item
			else:
				return null
		inventory_items.append_array(gear.slots.map(same_item))
	return inventory_items.filter(func(item: NumberItem) -> bool: return is_instance_valid(item))

func put_to_slot(item: Item, from_world: bool = false, gears: Array[Gear] = []) -> bool:
	if gears.is_empty():
		gears = get_gear_sort_by_durability()
	gears = gears.filter(func(gear: Gear): return is_instance_valid(gear) and gear.has_empty_slot())
	if not gears.is_empty():
		var target_gear := gears.front() as Gear
		if target_gear.add_to_slot(item):
			if from_world and is_instance_valid(item.get_parent()):
				item.get_parent().remove_child(item)
			return true
	return false

func stack_item(item: NumberItem,inventory_items: Array[NumberItem]) -> bool:
	while not inventory_items.is_empty():
		var inventory_item := inventory_items.pop_front() as NumberItem
		var number_can_stack = min(item.number, inventory_item.get_resource().stack_limit - inventory_item.number)
		inventory_item.number += number_can_stack
		item.number -= number_can_stack
		if item.number == 0:
			return true
	return false

func find_item(item_id: int) -> Item:
	for slot_item in equipment_slots:
		if is_instance_valid(slot_item):
			if slot_item.get_item_id() == item_id:
				return slot_item
			if slot_item is Gear:
				for sub_item in (slot_item as Gear).slots:
					if is_instance_valid(sub_item) and (sub_item as Item).get_item_id() == item_id:
						return sub_item as Item
	return null

func has_item(item_id: int) -> bool:
	return find_item(item_id) != null

func consume_item(item_id: int, count: int = 1) -> bool:
	var remaining: int = count
	var consumed_any: bool = false
	for idx in range(equipment_slots.size()):
		var slot_item: Item = equipment_slots[idx]
		if not is_instance_valid(slot_item):
			continue
		if slot_item is Gear:
			var g: Gear = slot_item as Gear
			for i in range(g.slots.size()):
				var sub_item: Item = g.slots[i] as Item
				if is_instance_valid(sub_item) and sub_item.get_item_id() == item_id:
					consumed_any = true
					if sub_item is NumberItem:
						var num_item: NumberItem = sub_item as NumberItem
						var take: int = mini(remaining, num_item.number)
						num_item.number -= take
						remaining -= take
						if num_item.number <= 0:
							g.slots[i] = null
							num_item.queue_free()
					else:
						g.slots[i] = null
						sub_item.queue_free()
						remaining -= 1
					if remaining <= 0:
						update_inventory_ui()
						return true
		elif slot_item.get_item_id() == item_id:
			consumed_any = true
			if slot_item is NumberItem:
				var num_slot: NumberItem = slot_item as NumberItem
				var take: int = mini(remaining, num_slot.number)
				num_slot.number -= take
				remaining -= take
				if num_slot.number <= 0:
					equipment_slots[idx] = null
					equipment_changed.emit(idx, null)
					num_slot.queue_free()
			else:
				equipment_slots[idx] = null
				equipment_changed.emit(idx, null)
				slot_item.queue_free()
				remaining -= 1
			if remaining <= 0:
				update_inventory_ui()
				return true
	if consumed_any:
		update_inventory_ui()
	return remaining <= 0

func get_equipment_type(item: Item) -> int:
	if item is Gear:
		return item.resource.type + 1
	elif item is MainWeapon:
		return EquipmentType.MAIN_WEAPON
	elif item is Pistol:
		return EquipmentType.PISTOL
	elif item is Knife or item is MeleeWeapon:
		return EquipmentType.MELEE_WEAPON
	return EquipmentType.SIMPLE_ITEM

func _rescue_gear_contents(gear: Gear) -> Array[Item]:
	var rescued: Array[Item] = []
	if not is_instance_valid(gear):
		return rescued
	for i in range(gear.slots.size()):
		var sub: Item = gear.slots[i]
		if is_instance_valid(sub):
			rescued.append(sub)
		gear.slots[i] = null
	return rescued

func _restore_or_spill_items(items: Array[Item]) -> void:
	for sub_item in items:
		if is_instance_valid(sub_item) and not put_to_inventory(sub_item, false):
			drop_item_node(sub_item)

func ui_equip_item(type: EquipmentType, item_id: int) -> void:
	var item := instance_from_id(item_id) as Item
	if not is_instance_valid(item):
		return
	var item_in_slot := equipment_slots[type]
	var stored_items: Array[Item] = []
	if is_instance_valid(item_in_slot) and (not item_in_slot is Knife or not put_to_inventory(item_in_slot, false)):
		if item_in_slot is Gear:
			stored_items = _rescue_gear_contents(item_in_slot as Gear)
		drop_item(type)
	equipment_slots[type] = item
	equipment_changed.emit(type, item)
	slot_item_changed.emit(type, item)
	
	var item_parent := item.get_parent()
	if is_instance_valid(item_parent):
		item_parent.remove_child(item)
	_restore_or_spill_items(stored_items)
	update_inventory_ui()

func drop_item(type: EquipmentType, slot_index: int = -1, update_ui: bool = false) -> void:
	var item: Item
	if slot_index == -1:
		item = equipment_slots[type]
		equipment_slots[type] = null
		equipment_changed.emit(type, equipment_slots[type])
	else:
		var slots := equipment_slots[type].slots as Array[Item]
		item = slots[slot_index]
		slots[slot_index] = null
	if not is_instance_valid(item):
		return
	if is_inside_tree() and has_node("/root/AudioManager"):
		AudioManager.play_item_drop(item is Gear, global_position)
	if is_instance_valid(owner) and is_instance_valid(owner.get_parent()):
		item.position = owner.global_position + Vector2(randf_range(-16.0, 16.0), randf_range(12.0, 24.0))
		owner.get_parent().call_deferred('add_child', item)
	elif is_instance_valid(owner):
		item.position = owner.global_position + Vector2(randf_range(-16.0, 16.0), randf_range(12.0, 24.0))
	if update_ui:
		slot_item_changed.emit(type, equipment_slots[type])

func ui_put_item_to_slot(type: EquipmentType, index: int, item_id: int) -> void:
	if type < 0 or type >= equipment_slots.size():
		return
	var gear := equipment_slots[type] as Gear
	if not is_instance_valid(gear):
		return
	var item := instance_from_id(item_id) as Item
	if not is_instance_valid(item):
		return
	if gear.slots.size() <= index:
		gear.slots.resize(index + 1)
	
	var existing_item := gear.slots[index]
	if is_instance_valid(existing_item) and existing_item != item:
		if existing_item is NumberItem and item is NumberItem and existing_item.get_item_id() == item.get_item_id():
			var can_stack: int = min(item.number, existing_item.get_resource().stack_limit - existing_item.number)
			existing_item.number += can_stack
			item.number -= can_stack
			if item.number == 0:
				if is_instance_valid(item.get_parent()):
					item.get_parent().remove_child(item)
				item.queue_free()
				slot_item_changed.emit(type, gear)
				return
		if not put_to_inventory(existing_item, false):
			return
			
	gear.slots[index] = item
	slot_item_changed.emit(type, gear)
	if is_instance_valid(item.get_parent()):
		item.get_parent().remove_child(item)

func ui_swap_item(type: EquipmentType, index: int, from_type: EquipmentType, from_index: int = -1) -> void:
	var gear = equipment_slots[type] as Gear
	if not is_instance_valid(gear):
		return
	if gear.slots.size() <= index:
		gear.slots.resize(index + 1)
	if from_index == -1:
		var source_item: Item = equipment_slots[from_type]
		if not is_instance_valid(source_item):
			return
		var displaced: Item = gear.slots[index] as Item
		var rescued: Array[Item] = []
		if source_item is Gear:
			rescued = _rescue_gear_contents(source_item as Gear)
		equipment_slots[from_type] = null
		gear.slots[index] = source_item
		equipment_changed.emit(from_type, null)
		slot_item_changed.emit(from_type, null)
		if is_instance_valid(displaced):
			_restore_or_spill_items([displaced])
		if not rescued.is_empty():
			_restore_or_spill_items(rescued)
	else:
		var from_gear = equipment_slots[from_type] as Gear
		if not is_instance_valid(from_gear) or from_gear.slots.size() <= from_index:
			return
		var temp := gear.slots[index] as Item
		gear.slots[index] = from_gear.slots[from_index]
		from_gear.slots[from_index] = temp
		slot_item_changed.emit(from_type, from_gear)
	slot_item_changed.emit(type, gear)

func ui_split_item(item: NumberItem) -> void:
	if not put_to_slot(item):
		item.position = owner.global_position
		owner.get_parent().call_deferred('add_child', item)
	update_inventory_ui()

func ui_equip_knife(item_id: int, from_type: EquipmentType, from_index: int = -1) -> void:
	if from_index != -1:
		equipment_slots[from_type].slots[from_index] = null
	ui_equip_item(EquipmentType.MELEE_WEAPON, item_id)
	update_inventory_ui()

func equip_item_from_inventory(item: Item) -> bool:
	if not is_instance_valid(item) or not item.is_equipment():
		return false
	var target_type := get_equipment_type(item)
	if target_type == EquipmentType.SIMPLE_ITEM or target_type < 0 or target_type >= equipment_slots.size():
		return false
		
	# 1. Locate where this item is currently stored (gear pocket / backpack slot)
	var found_gear: Gear = null
	var found_index := -1
	for gear_idx in range(equipment_slots.size()):
		var g = equipment_slots[gear_idx]
		if is_instance_valid(g) and g is Gear:
			for s_idx in range(g.slots.size()):
				if g.slots[s_idx] == item:
					found_gear = g
					found_index = s_idx
					break
		if found_gear:
			break
			
	# Remove item from its current container slot
	if found_gear and found_index != -1:
		found_gear.slots[found_index] = null
		
	# 2. Check if there's already an item in target equipment slot
	var old_equipped := equipment_slots[target_type]
	if is_instance_valid(old_equipped):
		# If replacing gear (e.g. backpack or vest), transfer internal items
		if old_equipped is Gear and item is Gear:
			var old_sub_items: Array[Item] = []
			for sub in old_equipped.slots:
				if is_instance_valid(sub):
					old_sub_items.append(sub)
			old_equipped.slots.fill(null)
			equipment_slots[target_type] = item
			for sub in old_sub_items:
				if not put_to_inventory(sub, false):
					drop_item_node(sub)
		else:
			equipment_slots[target_type] = item
			
		# Place old equipped item into the vacated slot or inventory
		if found_gear and found_index != -1 and found_gear.slots.size() > found_index and found_gear.slots[found_index] == null:
			found_gear.slots[found_index] = old_equipped
		else:
			if not put_to_inventory(old_equipped, false):
				drop_item_node(old_equipped)
	else:
		equipment_slots[target_type] = item

	# Remove from ground if it was lying on ground
	if is_instance_valid(item.get_parent()) and item.get_parent() != self:
		item.get_parent().remove_child(item)

	equipment_changed.emit(target_type, item)
	slot_item_changed.emit(target_type, item)

	# 3. Synchronize player weapon state
	if is_instance_valid(owner) and "state_machine" in owner and is_instance_valid(owner.state_machine):
		if target_type == EquipmentType.MAIN_WEAPON:
			owner.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
		elif target_type == EquipmentType.PISTOL:
			owner.state_machine.switch_weapon(PlayerStateMachine.WeaponState.PISTOL, true)
		elif target_type == EquipmentType.MELEE_WEAPON:
			owner.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MELEE_WEAPON, true)

	if is_instance_valid(owner) and owner.has_method("update_weapon_hud"):
		owner.update_weapon_hud()
	if is_inside_tree() and has_node("/root/AudioManager"):
		AudioManager.play_item_pickup(true, global_position)
	update_inventory_ui()
	return true

func unequip_item(item: Item) -> bool:
	if not is_instance_valid(item):
		return false
	var slot_type := -1
	for i in range(equipment_slots.size()):
		if equipment_slots[i] == item:
			slot_type = i
			break
	if slot_type == -1:
		return false
		
	var stored_items: Array[Item] = []
	if item is Gear:
		stored_items = _rescue_gear_contents(item as Gear)
	equipment_slots[slot_type] = null
	equipment_changed.emit(slot_type, null)
	slot_item_changed.emit(slot_type, null)
	
	if not put_to_slot(item, false):
		drop_item_node(item)
	_restore_or_spill_items(stored_items)
		
	if is_instance_valid(owner) and "state_machine" in owner and is_instance_valid(owner.state_machine):
		if slot_type == EquipmentType.MAIN_WEAPON or slot_type == EquipmentType.PISTOL:
			owner.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MELEE_WEAPON, true)
	if is_instance_valid(owner) and owner.has_method("update_weapon_hud"):
		owner.update_weapon_hud()
	update_inventory_ui()
	return true

func drop_item_node(item: Item) -> void:
	if not is_instance_valid(item):
		return
	item.update_ground_visual()
	if is_inside_tree() and has_node("/root/AudioManager"):
		AudioManager.play_item_drop(item is Gear, global_position)
	if is_instance_valid(owner) and is_instance_valid(owner.get_parent()):
		item.position = owner.global_position + Vector2(randf_range(-16.0, 16.0), randf_range(12.0, 24.0))
		owner.get_parent().call_deferred('add_child', item)
	elif is_instance_valid(owner):
		item.position = owner.global_position + Vector2(randf_range(-16.0, 16.0), randf_range(12.0, 24.0))

func drop_item_from_inventory(item: Item) -> bool:
	if not is_instance_valid(item):
		return false
	for i in range(equipment_slots.size()):
		if equipment_slots[i] == item:
			drop_item(i, -1, true)
			return true
	for g in equipment_slots:
		if is_instance_valid(g) and g is Gear:
			for idx in range(g.slots.size()):
				if g.slots[idx] == item:
					g.slots[idx] = null
					drop_item_node(item)
					update_inventory_ui()
					return true
	return false

func update_inventory_ui() -> void:
	for i in range(equipment_slots.size()):
		var item := equipment_slots[i] as Item
		slot_item_changed.emit(i, item)

func serialize() -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	for i in range(equipment_slots.size()):
		var item: Item = equipment_slots[i]
		if not is_instance_valid(item):
			continue
		if i == 0:
			var player_slot = equipment_slots[0] as Gear
			if is_instance_valid(player_slot):
				var player_dict = {
					"slot": 0,
					"is_player_slot": true,
					"slots": []
				}
				for internal_item in player_slot.slots:
					if is_instance_valid(internal_item):
						player_dict["slots"].append(_serialize_item_entry(internal_item))
					else:
						player_dict["slots"].append(null)
				data.append(player_dict)
			continue
			
		var item_dict := _serialize_item_entry(item)
		item_dict["slot"] = i
		data.append(item_dict)
	return data

func _serialize_item_entry(item: Item) -> Dictionary:
	if not is_instance_valid(item):
		return {}
	var dict := {
		"id": item.get_item_id(),
		"durability": item.durability if "durability" in item else 100,
		"number": item.number if item is NumberItem else 1,
		"slots": []
	}
	if item is RangedWeapon:
		dict["ammo_id"] = item.round.get_item_id() if is_instance_valid(item.round) else -1
		dict["ammo_count"] = item.round.number if is_instance_valid(item.round) else 0
		dict["scope_id"] = item.scope.get_item_id() if is_instance_valid(item.scope) else -1
		dict["silencer_id"] = item.silencer.get_item_id() if is_instance_valid(item.silencer) else -1
		dict["attachment_id"] = item.attachment.get_item_id() if is_instance_valid(item.attachment) else -1
	if item is Gear:
		for internal_item in item.slots:
			if is_instance_valid(internal_item):
				dict["slots"].append(_serialize_item_entry(internal_item))
			else:
				dict["slots"].append(null)
	return dict

func _deserialize_item_entry(data: Dictionary) -> Item:
	if data.is_empty():
		return null
	var item_id: int = data.get("id", -1)
	if item_id < 0:
		return null
	var item := ItemCreator.create_item_from_id(item_id)
	if not item:
		return null
	if "durability" in item and data.has("durability"):
		item.durability = data["durability"]
	if item is NumberItem and data.has("number"):
		item.number = data["number"]
	if item is RangedWeapon:
		var ammo_id: int = data.get("ammo_id", -1)
		var ammo_count: int = data.get("ammo_count", 0)
		if ammo_id >= 0 and ammo_count > 0:
			var ammo_item := ItemCreator.create_item_from_id(ammo_id)
			if ammo_item is NumberItem:
				ammo_item.number = ammo_count
			item.round = ammo_item
		var scope_id: int = data.get("scope_id", -1)
		if scope_id >= 0:
			item.scope = ItemCreator.create_item_from_id(scope_id)
		var silencer_id: int = data.get("silencer_id", -1)
		if silencer_id >= 0:
			item.silencer = ItemCreator.create_item_from_id(silencer_id)
		var attachment_id: int = data.get("attachment_id", -1)
		if attachment_id >= 0:
			item.attachment = ItemCreator.create_item_from_id(attachment_id)
	if item is Gear and data.has("slots"):
		var inner_slots_data: Array = data["slots"]
		for s_idx in range(mini(inner_slots_data.size(), item.slots.size())):
			var s_data = inner_slots_data[s_idx]
			if s_data != null and s_data is Dictionary:
				item.slots[s_idx] = _deserialize_item_entry(s_data)
	return item

func _free_item_tree(item: Item) -> void:
	if not is_instance_valid(item):
		return
	if item is Gear:
		for i in range((item as Gear).slots.size()):
			var sub: Item = (item as Gear).slots[i]
			(item as Gear).slots[i] = null
			_free_item_tree(sub)
	elif item is RangedWeapon:
		var rw := item as RangedWeapon
		if is_instance_valid(rw.round):
			rw.round.queue_free()
			rw.round = null
		if is_instance_valid(rw.scope):
			rw.scope.queue_free()
			rw.scope = null
		if is_instance_valid(rw.silencer):
			rw.silencer.queue_free()
			rw.silencer = null
		if is_instance_valid(rw.attachment):
			rw.attachment.queue_free()
			rw.attachment = null
	item.queue_free()

func deserialize(data: Array) -> void:
	# Ensure equipment_slots[0] is always a valid player_slot Gear and clear stale pocket items
	if not is_instance_valid(equipment_slots[0]) or not (equipment_slots[0] is Gear):
		equipment_slots[0] = Gear.create_player_slot()
	else:
		var p_slot := equipment_slots[0] as Gear
		for s_idx in range(p_slot.slots.size()):
			if is_instance_valid(p_slot.slots[s_idx]):
				_free_item_tree(p_slot.slots[s_idx])
				p_slot.slots[s_idx] = null
		slot_item_changed.emit(0, p_slot)

	for i in range(1, equipment_slots.size()):
		if is_instance_valid(equipment_slots[i]):
			_free_item_tree(equipment_slots[i])
			equipment_slots[i] = null
			equipment_changed.emit(i, null)
			slot_item_changed.emit(i, null)

	for item_data in data:
		var slot_idx: int = item_data.get("slot", -1)
		if slot_idx == 0:
			var player_slot = equipment_slots[0] as Gear
			if is_instance_valid(player_slot) and item_data.has("slots"):
				var internal_slots_data: Array = item_data["slots"]
				for s_idx in range(mini(internal_slots_data.size(), player_slot.slots.size())):
					var s_data = internal_slots_data[s_idx]
					if s_data != null and s_data is Dictionary:
						player_slot.slots[s_idx] = _deserialize_item_entry(s_data)
			continue

		if slot_idx < 1 or slot_idx >= equipment_slots.size():
			continue
		var item := _deserialize_item_entry(item_data)
		if not item:
			continue
		equipment_slots[slot_idx] = item
		equipment_changed.emit(slot_idx, item)
		slot_item_changed.emit(slot_idx, item)
	update_inventory_ui()

