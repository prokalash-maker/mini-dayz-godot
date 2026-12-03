extends Node


class ItemAction:
	var name: StringName
	var action: Callable
	
	func _init(name: StringName, action: Callable):
		self.name = name
		self.action = action
	
class CraftingRecipe:
	class Component:
		var item_id: int
		var quantitiy: int
		var consumed: bool
		
		func _init(item_id: int, quantitiy: int, consumed: bool):
			self.item_id = item_id
			self.quantitiy = quantitiy
			self.consumed = consumed
	
	var components: Array[Component]
	var result: ItemResource
	var result_id: int = 0
	var result_quantity: int = 1
	var is_number_item: bool
	
	func add_component(item_id: int, quantitiy: int = 1, consumed: bool = true) -> CraftingRecipe:
		components.append(Component.new(item_id, quantitiy, consumed))
		return self
	
	func get_component(item_id: int) -> Component:
		for c in components:
			if c.item_id == item_id:
				return c
		return null
	
	func set_result(res: ItemResource, is_number_item: bool = true, res_id: int = 0, quantity: int = 1) -> CraftingRecipe:
		result = res
		self.is_number_item = is_number_item
		self.result_id = res_id if res_id != 0 else (res.id if res else 0)
		self.result_quantity = quantity
		return self
	
	func is_components(item: Item) -> bool:
		if not is_instance_valid(item):
			return false
		var id := item.get_item_id()
		for c in components:
			if c.item_id == id:
				return true
		return false
	
	func can_craft(item1: Item, item2: Item) -> bool:
		if is_components(item1) and is_components(item2):
			var c1 := get_component(item1.get_item_id())
			var c2 := get_component(item2.get_item_id())
			if c1 == null or c2 == null or c1 == c2:
				return false
			return (not (c1.consumed and item1 is NumberItem) or item1.number >= c1.quantitiy) \
				and (not (c2.consumed and item2 is NumberItem) or item2.number >= c2.quantitiy)
		return false


var crafting_recipes: Array[CraftingRecipe]
var equipment_slots: Array[Item]
var show_spin_box: Callable
var update_inventory_ui: Callable
var put_to_inventory: Callable

const FireplaceScene := preload("res://scenes/environment/fireplace.tscn")
const CivilianTentScene := preload("res://scenes/environment/civilian_tent.tscn")
const ThrownGrenadeScene := preload("res://scenes/combat/thrown_grenade.tscn")
const ThrownMolotovScene := preload("res://scenes/combat/thrown_molotov.tscn")
const FlareEntityScene := preload("res://scenes/combat/flare_entity.tscn")
const GardenPlotScene := preload("res://scenes/environment/garden_plot.tscn")
const BearTrapScene := preload("res://scenes/environment/bear_trap.tscn")
const LandmineScene := preload("res://scenes/environment/landmine.tscn")
const BarbedWireScene := preload("res://scenes/environment/barbed_wire.tscn")

func get_player_inventory() -> PlayerInventory:
	var p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p):
		if "inventory" in p and is_instance_valid(p.get("inventory")):
			return p.get("inventory") as PlayerInventory
		elif p.has_node("Inventory"):
			return p.get_node("Inventory") as PlayerInventory
	return null

func get_current_equipment_slots() -> Array[Item]:
	var inv := get_player_inventory()
	if is_instance_valid(inv):
		equipment_slots = inv.equipment_slots
		return equipment_slots
	return equipment_slots

var weapon_reload = func(weapon: RangedWeapon, ammo: NumberItem) -> void:
	if not is_instance_valid(weapon) or not is_instance_valid(ammo):
		return
	var res: RangedWeaponResource = weapon.get_resource()
	if not res:
		return
	
	var cur_slots: Array[Item] = get_current_equipment_slots()
	
	# Initial reload from given ammo stack
	weapon.reload(ammo)
	if ammo.number <= 0:
		for gear in cur_slots:
			if is_instance_valid(gear) and gear is Gear:
				for i in range(gear.slots.size()):
					if gear.slots[i] == ammo:
						gear.slots[i] = null
						break
		ammo.queue_free()

	# If weapon still needs ammo, look for additional matching ammo stacks in inventory
	if weapon.get_round_count() < res.mag_size:
		for gear in cur_slots:
			if is_instance_valid(gear) and gear is Gear:
				for i in range(gear.slots.size()):
					var sub = gear.slots[i]
					if is_instance_valid(sub) and sub is NumberItem and sub != ammo:
						if res.ammo_type.has(sub.get_item_id()) and sub.number > 0:
							weapon.reload(sub)
							if sub.number <= 0:
								gear.slots[i] = null
								sub.queue_free()
							if weapon.get_round_count() >= res.mag_size:
								break
				if weapon.get_round_count() >= res.mag_size:
					break

	if has_node("/root/AudioManager"):
		AudioManager.play_reload(weapon.get_item_name(), Vector2.ZERO)
	var p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and p.has_method("update_weapon_hud"):
		p.update_weapon_hud()
	if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
		p.inventory.update_inventory_ui()
	elif update_inventory_ui:
		update_inventory_ui.call()

var eject_ammo_to_inventory = func(weapon: RangedWeapon):
	if not is_instance_valid(weapon):
		return
	var ammo := weapon.eject()
	if is_instance_valid(ammo):
		_give_or_drop_item(ammo)
	var p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and p.has_method("update_weapon_hud"):
		p.update_weapon_hud()
	if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
		p.inventory.update_inventory_ui()
	elif update_inventory_ui:
		update_inventory_ui.call()

func _init():
	crafting_recipes = [
		# 1. Rope (17) + Burlap sack (19) = Bag (143, 3 slots)
		CraftingRecipe.new().add_component(17).add_component(19)
		.set_result(Gear.RES_TABLE.get(143), false, 143, 1),
		
		# 2. Bag (143) + 3 Wood sticks (14) = Improvised Bag (146, 5 slots)
		CraftingRecipe.new().add_component(14, 3).add_component(143, 1)
		.set_result(Gear.RES_TABLE.get(146), false, 146, 1),
		
		# 3. 5 Rags (22) = 1 Bandage (23)
		CraftingRecipe.new().add_component(22, 5)
		.set_result(NumberItem.RES_TABLE.get(23), true, 23, 1),

		# 4. Wood piles (15) + Rag (22) = Campfire kit (16)
		CraftingRecipe.new().add_component(15).add_component(22)
		.set_result(NumberItem.RES_TABLE.get(16), true, 16, 1),
		
		# 5. Wood piles (15) + Papers (18) = Campfire kit (16)
		CraftingRecipe.new().add_component(15).add_component(18)
		.set_result(NumberItem.RES_TABLE.get(16), true, 16, 1),
		
		# 6. Wood piles (15) + 3 Wood sticks (14) = Campfire kit (16)
		CraftingRecipe.new().add_component(15).add_component(14, 3)
		.set_result(NumberItem.RES_TABLE.get(16), true, 16, 1),
		
		# 7. Wood sticks (14) + Knife (162/163/164) = 5 Crafted arrows (11)
		CraftingRecipe.new().add_component(14).add_component(162, 1, false)
		.set_result(NumberItem.RES_TABLE.get(11), true, 11, 5),
		CraftingRecipe.new().add_component(14).add_component(163, 1, false)
		.set_result(NumberItem.RES_TABLE.get(11), true, 11, 5),
		CraftingRecipe.new().add_component(14).add_component(164, 1, false)
		.set_result(NumberItem.RES_TABLE.get(11), true, 11, 5),
		
		# 8. Ashwood stick (13) + Rope (17) = Improvised Bow (165)
		CraftingRecipe.new().add_component(13).add_component(17)
		.set_result(MainWeapon.RES_TABLE.get(165), false, 165, 1),

		# 9. Wood Stick (14) + Bandage (23) = Splint (heals fracture / morphine effect) (26)
		CraftingRecipe.new().add_component(14).add_component(23)
		.set_result(NumberItem.RES_TABLE.get(26), true, 26, 1),

		# 10. Burlap Sack (19) + Knife (162/163/164) = 2 Rags (22)
		CraftingRecipe.new().add_component(19).add_component(162, 1, false)
		.set_result(NumberItem.RES_TABLE.get(22), true, 22, 2),
		CraftingRecipe.new().add_component(19).add_component(163, 1, false)
		.set_result(NumberItem.RES_TABLE.get(22), true, 22, 2),
		CraftingRecipe.new().add_component(19).add_component(164, 1, false)
		.set_result(NumberItem.RES_TABLE.get(22), true, 22, 2),

		# 11. Wood Piles (15) + Axe/Hatchet (151/154/155) = 3 Wood Sticks (14)
		CraftingRecipe.new().add_component(15).add_component(151, 1, false)
		.set_result(NumberItem.RES_TABLE.get(14), true, 14, 3),
		CraftingRecipe.new().add_component(15).add_component(154, 1, false)
		.set_result(NumberItem.RES_TABLE.get(14), true, 14, 3),
		CraftingRecipe.new().add_component(15).add_component(155, 1, false)
		.set_result(NumberItem.RES_TABLE.get(14), true, 14, 3),

		# 12. Improvised Bag (146) + Knife (162/163/164) = Dismantle into Bag (143)
		CraftingRecipe.new().add_component(146).add_component(162, 1, false)
		.set_result(Gear.RES_TABLE.get(143), false, 143, 1),
		CraftingRecipe.new().add_component(146).add_component(163, 1, false)
		.set_result(Gear.RES_TABLE.get(143), false, 143, 1),
		CraftingRecipe.new().add_component(146).add_component(164, 1, false)
		.set_result(Gear.RES_TABLE.get(143), false, 143, 1),

		# 13. [Project Zomboid inspired] Wood Sticks (14, 5x) = Campfire Kit (16)
		CraftingRecipe.new().add_component(14, 5)
		.set_result(NumberItem.RES_TABLE.get(16), true, 16, 1),

		# 14. [Project Zomboid inspired] Wood Sticks (14, 3x) + Rope (17) = Barricade / Wood Piles (15)
		CraftingRecipe.new().add_component(14, 3).add_component(17, 1)
		.set_result(NumberItem.RES_TABLE.get(15), true, 15, 1),
	]

func setup(inventory: PlayerInventory, show_spin_box: Callable) -> void:
	equipment_slots = inventory.equipment_slots
	put_to_inventory = inventory.put_to_inventory
	update_inventory_ui = inventory.update_inventory_ui
	self.show_spin_box = show_spin_box

func create_options(item: Item) -> Array[ItemAction]:
	var options: Array[ItemAction]
	var cur_slots := get_current_equipment_slots()
	
	if item is NumberItem:
		if item.resource.stackable and item.number > 1:
			options.append(ItemAction.new('Split', show_spin_box.bind(item)))

		if item.get_item_id() in range(13):
			options.append_array(create_reload_options(item))
			
		var m_id := item.get_item_id()
		if m_id == 23 or m_id == 22:
			options.append(ItemAction.new('Bandage', func() -> void:
				if has_node("/root/AudioManager"):
					AudioManager.play_consume("bandage")
				if SurvivalSystem.instance:
					SurvivalSystem.instance.use_item(item)
				else:
					PlayerStatus.is_bleeding = false
					if item.resource.stackable and item.number > 1:
						item.number -= 1
					else:
						_remove_item_from_inventory(item, get_current_equipment_slots())
						item.queue_free()
				update_inventory_ui.call()
			))
		elif m_id == 25:
			options.append(ItemAction.new('Take Antibiotics', func() -> void:
				if has_node("/root/AudioManager"):
					AudioManager.play_consume("vitamins")
				if SurvivalSystem.instance:
					SurvivalSystem.instance.use_item(item)
				else:
					PlayerStatus.is_sick = false
					if item.resource.stackable and item.number > 1:
						item.number -= 1
					else:
						_remove_item_from_inventory(item, get_current_equipment_slots())
						item.queue_free()
				update_inventory_ui.call()
			))
		elif m_id == 24:
			options.append(ItemAction.new('Take Vitamins', func() -> void:
				if has_node("/root/AudioManager"):
					AudioManager.play_consume("vitamins")
				if SurvivalSystem.instance:
					SurvivalSystem.instance.use_item(item)
				else:
					PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + 10.0)
					PlayerStatus.temperature = minf(100.0, PlayerStatus.temperature + 15.0)
					if item.resource.stackable and item.number > 1:
						item.number -= 1
					else:
						_remove_item_from_inventory(item, get_current_equipment_slots())
						item.queue_free()
				update_inventory_ui.call()
			))
		elif m_id == 26:
			options.append(ItemAction.new('Inject Morphine', func() -> void:
				if has_node("/root/AudioManager"):
					AudioManager.play_consume("bandage")
				if SurvivalSystem.instance:
					SurvivalSystem.instance.use_item(item)
				else:
					PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + 20.0)
					if item.resource.stackable and item.number > 1:
						item.number -= 1
					else:
						_remove_item_from_inventory(item, get_current_equipment_slots())
						item.queue_free()
				update_inventory_ui.call()
			))
		elif m_id == 16: # Campfire kit
			options.append(ItemAction.new('Deploy Fireplace', func() -> void:
				deploy_campfire(item)
			))
		elif m_id == 28: # F-1 Grenade
			options.append(ItemAction.new('Throw Grenade', func() -> void:
				throw_grenade(item)
			))
		elif m_id == 29: # Molotov
			options.append(ItemAction.new('Throw Molotov', func() -> void:
				throw_molotov(item)
			))
		elif m_id == 27: # Flare
			options.append(ItemAction.new('Light Flare', func() -> void:
				light_flare(item)
			))
		elif m_id == 30: # Duct Tape
			options.append_array(create_patch_options(item))
		elif m_id in [36, 37, 38, 39, 40]: # Scopes
			options.append_array(create_scope_attach_options(item))
		elif m_id in [41, 42]: # Silencers
			options.append_array(create_silencer_attach_options(item))
		elif m_id in [33, 34, 35]: # Choke, Bandolier, Magpul
			options.append_array(create_mod_attach_options(item))
			
		if item.get_resource() is StatusItemResource:
			var consume_label: String = 'Consume'
			if m_id == 81:
				consume_label = 'Transfuse Blood'
			elif m_id == 80:
				consume_label = 'Inject Saline'
			elif m_id == 84:
				consume_label = 'Use Heat Pack'
			options.append(ItemAction.new(consume_label, func() -> void:
				if has_node("/root/AudioManager"):
					var res := item.get_resource() as StatusItemResource
					if m_id in [80, 81]:
						AudioManager.play_consume("bandage")
					elif m_id == 84:
						AudioManager.play_consume("vitamins")
					elif res.drink > 0:
						AudioManager.play_consume("drink")
					elif res.item_name.to_lower().contains("apple"):
						AudioManager.play_consume("food_crunchy")
					else:
						AudioManager.play_consume("food")
				if SurvivalSystem.instance:
					SurvivalSystem.instance.use_item(item)
				else:
					PlayerStatus.health += item.get_resource().health
					PlayerStatus.hunger += item.get_resource().hunger
					PlayerStatus.thirst += item.get_resource().drink
					PlayerStatus.temperature += item.get_resource().heat
					if item.get_resource().stackable and item.number > 1:
						item.number -= 1
					else:
						_remove_item_from_inventory(item, get_current_equipment_slots())
						item.queue_free()
				update_inventory_ui.call()
			))
		if m_id in [82, 83]:
			var p_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
			if is_instance_valid(p_node) and _is_near_fireplace(p_node.global_position, 120.0):
				options.append(ItemAction.new('Boil & Purify Water', func() -> void:
					purify_water_at_fire(item)
				))

	# Craft items (Radio, Hacksaw, Cleaning Kit, Sewing Kit, Fishing Rods, Seeds)
	var it_id := item.get_item_id()
	if it_id == 89: # Radio
		options.append(ItemAction.new('Scan Frequencies', func() -> void:
			scan_radio(item)
		))
	elif it_id == 90: # Hacksaw
		options.append_array(create_hacksaw_options(item))
	elif it_id == 91: # Cleaning Kit
		options.append_array(create_cleaning_options(item))
	elif it_id == 92: # Sewing Kit
		options.append_array(create_sewing_options(item))
	elif it_id == 93 or it_id == 94: # Fishing Rods
		options.append(ItemAction.new('Fish at Water', func() -> void:
			fish_at_water(item)
		))
	elif it_id == 86: # Tomato seeds
		options.append(ItemAction.new('Plant Tomato Seeds', func() -> void:
			plant_seeds(item, 0)
		))
	elif it_id == 87: # Pepper seeds
		options.append(ItemAction.new('Plant Pepper Seeds', func() -> void:
			plant_seeds(item, 1)
		))
	elif it_id == 88: # Zucchini seeds
		options.append(ItemAction.new('Plant Zucchini Seeds', func() -> void:
			plant_seeds(item, 2)
		))
	elif it_id == 44: # Bear Trap
		options.append(ItemAction.new('Deploy Bear Trap', func() -> void:
			deploy_bear_trap(item)
		))
	elif it_id == 45: # Landmine
		options.append(ItemAction.new('Arm Landmine', func() -> void:
			arm_landmine(item)
		))
	elif it_id == 43: # Barbed Wire
		options.append(ItemAction.new('Deploy Barbed Wire', func() -> void:
			deploy_barbed_wire(item)
		))
	elif it_id == 202: # Evacuation Keycard
		options.append(ItemAction.new('Locate Extraction Boat', func() -> void:
			locate_extraction_boat(item)
		))
	elif it_id == 31: # Gasoline
		var p_gas := get_tree().get_first_node_in_group("player") as Node2D
		if is_instance_valid(p_gas):
			var veh := _find_nearby_vehicle(p_gas.global_position, 130.0)
			if veh:
				options.append(ItemAction.new('Refuel Vehicle', func() -> void:
					refuel_nearby_vehicle(veh, item)
				))
	elif it_id == 32: # Car Toolbox
		var p_fix := get_tree().get_first_node_in_group("player") as Node2D
		if is_instance_valid(p_fix):
			var veh := _find_nearby_vehicle(p_fix.global_position, 130.0)
			if veh:
				options.append(ItemAction.new('Repair Vehicle', func() -> void:
					repair_nearby_vehicle(veh, item)
				))
	elif it_id == 15: # Wood Piles (Barricade Fortification Kit)
		options.append(ItemAction.new('Build Barricade', func() -> void:
			deploy_wood_barricade(item)
		))
		var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if is_instance_valid(player):
			var nearby_door = _find_nearby_unbarricaded_door(player.global_position, 80.0)
			if nearby_door:
				options.append(ItemAction.new('Barricade Door', func() -> void:
					barricade_nearby_door(nearby_door, item)
				))
			
	if item is RangedWeapon:
		var ranged_w := item as RangedWeapon
		var res: RangedWeaponResource = ranged_w.get_resource()
		if res and ranged_w.get_round_count() < res.mag_size:
			# Check if matching ammo exists in player inventory
			var found_ammo: NumberItem = null
			for gear in cur_slots:
				if is_instance_valid(gear) and gear is Gear:
					for sub in gear.slots:
						if is_instance_valid(sub) and sub is NumberItem:
							if res.ammo_type.has(sub.get_item_id()) and sub.number > 0:
								found_ammo = sub
								break
					if found_ammo:
						break
			if found_ammo:
				options.append(ItemAction.new('Load Ammo', func():
					weapon_reload.call(ranged_w, found_ammo)
				))
		if ranged_w.get_round_count() > 0:
			options.append(ItemAction.new('Eject', eject_ammo_to_inventory.bind(ranged_w)))
		if is_instance_valid(ranged_w.scope):
			options.append(ItemAction.new('Detach Scope', func() -> void:
				detach_scope_from_weapon(ranged_w)
			))
		if is_instance_valid(ranged_w.silencer):
			options.append(ItemAction.new('Detach Silencer', func() -> void:
				detach_silencer_from_weapon(ranged_w)
			))
		if is_instance_valid(ranged_w.attachment):
			options.append(ItemAction.new('Detach Attachment', func() -> void:
				detach_mod_from_weapon(ranged_w)
			))

	# Civilian Tent deployment
	if item.get_item_id() == 144: # civilian_tent
		options.append(ItemAction.new('Deploy Tent', func() -> void:
			deploy_tent(item)
		))

	# Tearing clothes into rags
	if can_tear_into_rags(item):
		var rag_count := get_rag_count_for_item(item)
		options.append(ItemAction.new('Tear into Rags (x%d) / Разрезать на тряпки' % rag_count, func() -> void:
			tear_into_rags(item)
		))

	# Equipment actions (Equip / Unequip)
	if item.is_equipment():
		var is_equipped := item in cur_slots
		if not is_equipped:
			options.append(ItemAction.new('Equip', func() -> void:
				var p = get_tree().get_first_node_in_group("player")
				if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
					p.inventory.equip_item_from_inventory(item)
			))
		else:
			options.append(ItemAction.new('Unequip', func() -> void:
				var p = get_tree().get_first_node_in_group("player")
				if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
					p.inventory.unequip_item(item)
			))

	# Context-menu crafting recipes available for this item
	options.append_array(get_inventory_crafting_options(item))

	# Drop action for all inventory items
	options.append(ItemAction.new('Drop', func() -> void:
		var p = get_tree().get_first_node_in_group("player")
		if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
			p.inventory.drop_item_from_inventory(item)
	))

	return options

func create_reload_options(ammo: NumberItem) -> Array[ItemAction]:
	var options: Array[ItemAction]
	var ammo_id := ammo.get_item_id()
	var cur_slots := get_current_equipment_slots()
	
	var main_w := cur_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] if cur_slots.size() > PlayerInventory.EquipmentType.MAIN_WEAPON else null
	if is_instance_valid(main_w) and main_w is RangedWeapon:
		var res: RangedWeaponResource = main_w.get_resource()
		if res and res.ammo_type.has(ammo_id) and main_w.get_round_count() < res.mag_size:
			options.append(ItemAction.new('Load into %s' % str(main_w.get_item_name()), weapon_reload.bind(main_w, ammo)))

	var sidearm := cur_slots[PlayerInventory.EquipmentType.PISTOL] if cur_slots.size() > PlayerInventory.EquipmentType.PISTOL else null
	if is_instance_valid(sidearm) and sidearm is RangedWeapon:
		var res: RangedWeaponResource = sidearm.get_resource()
		if res and res.ammo_type.has(ammo_id) and sidearm.get_round_count() < res.mag_size:
			options.append(ItemAction.new('Load into %s' % str(sidearm.get_item_name()), weapon_reload.bind(sidearm, ammo)))

	# Check any unequipped firearms in backpack/gear slots
	for gear in cur_slots:
		if is_instance_valid(gear) and gear is Gear:
			for sub in gear.slots:
				if is_instance_valid(sub) and sub is RangedWeapon and sub != main_w and sub != sidearm:
					var res: RangedWeaponResource = sub.get_resource()
					if res and res.ammo_type.has(ammo_id) and sub.get_round_count() < res.mag_size:
						options.append(ItemAction.new('Load into %s' % str(sub.get_item_name()), weapon_reload.bind(sub, ammo)))

	return options

func get_recipes(item1: Item, item2: Item) -> Array[CraftingRecipe]:
	return crafting_recipes.filter(func(c: CraftingRecipe) -> bool: return c.can_craft(item1, item2))

func create_crafting_options(intance1_id: int, intance2_id: int) -> Array[ItemAction]:
	var options: Array[ItemAction]
	var item1 := instance_from_id(intance1_id) as Item
	var item2 := instance_from_id(intance2_id) as Item
	if not is_instance_valid(item1) or not is_instance_valid(item2):
		return options
		
	for recipe in get_recipes(item1, item2):
		var res_name: String = recipe.result.item_name if recipe.result else "Item"
		var label := "Craft %s / Скрафтить" % res_name
		if recipe.result_quantity > 1:
			label = "Craft %s (x%d) / Скрафтить" % [res_name, recipe.result_quantity]
		options.append(ItemAction.new(label, func() -> void:
			execute_craft_recipe(recipe, [item1, item2])
		))
		
	# Dragging knife onto clothes/pants/fabric or vice versa
	var knife_item: Item = item1 if item1 is Knife else (item2 if item2 is Knife else null)
	var fabric_item: Item = item2 if item1 is Knife else (item1 if item2 is Knife else null)
	if knife_item and fabric_item and can_tear_into_rags(fabric_item):
		var rag_count := get_rag_count_for_item(fabric_item)
		options.append(ItemAction.new("Tear into Rags (x%d) / Разрезать на тряпки" % rag_count, func() -> void:
			tear_into_rags(fabric_item)
		))
		
	return options

func get_recipe_status(recipe: CraftingRecipe) -> Dictionary:
	var can_do := true
	var comp_status: Array[Dictionary] = []
	for comp in recipe.components:
		var current_qty := get_total_item_count(comp.item_id)
		var satisfied := current_qty >= comp.quantitiy
		if not satisfied:
			can_do = false
		comp_status.append({
			"item_id": comp.item_id,
			"needed": comp.quantitiy,
			"current": current_qty,
			"satisfied": satisfied,
			"consumed": comp.consumed
		})
	return {
		"recipe": recipe,
		"can_craft": can_do,
		"components": comp_status,
		"result_name": recipe.result.item_name if recipe.result else "Item",
		"result_quantity": recipe.result_quantity,
		"result_id": recipe.result_id
	}

func can_tear_into_rags(item: Item) -> bool:
	if not is_instance_valid(item):
		return false
	if item is Gear:
		var gear_res := item.get_resource() as GearResource
		if not gear_res:
			return false
		if gear_res.type == GearResource.GearType.CLOTHES or gear_res.type == GearResource.GearType.PANTS:
			return true
		if gear_res.type == GearResource.GearType.HELMET:
			var id := item.get_item_id()
			# Fabric headwear: Balaklava (120), Bandana (121), Baseball Cap (122), Ushanka (134), Warm Hat (135)
			if id in [120, 121, 122, 134, 135]:
				return true
	elif item is NumberItem and item.get_item_id() == 19: # Burlap Sack
		return true
	return false

func get_rag_count_for_item(item: Item) -> int:
	if item is Gear:
		var gear_res := item.get_resource() as GearResource
		if gear_res and (gear_res.type == GearResource.GearType.CLOTHES or gear_res.type == GearResource.GearType.PANTS):
			return 2
		elif gear_res and gear_res.type == GearResource.GearType.HELMET:
			return 1
	elif item is NumberItem and item.get_item_id() == 19:
		return 2
	return 2

func get_total_item_count(target_id: int) -> int:
	var items := get_all_inventory_items()
	var sum := 0
	for it in items:
		if is_instance_valid(it) and it.get_item_id() == target_id:
			if it is NumberItem:
				sum += it.number
			else:
				sum += 1
	return sum

func get_inventory_crafting_options(item: Item) -> Array[ItemAction]:
	var opts: Array[ItemAction] = []
	for recipe in crafting_recipes:
		if not recipe.is_components(item):
			continue
		var can_do := true
		for comp in recipe.components:
			if get_total_item_count(comp.item_id) < comp.quantitiy:
				can_do = false
				break
		
		if can_do:
			var res_name: String = recipe.result.item_name if recipe.result else "Item"
			var label := "Craft %s / Скрафтить" % res_name
			if recipe.result_quantity > 1:
				label = "Craft %s (x%d) / Скрафтить" % [res_name, recipe.result_quantity]
			opts.append(ItemAction.new(label, func() -> void:
				execute_craft_recipe(recipe)
			))
	return opts

func _consume_item_amount(item_id: int, amount: int, cur_slots: Array[Item]) -> void:
	var needed := amount
	var all_items := get_all_inventory_items()
	for it in all_items:
		if is_instance_valid(it) and it.get_item_id() == item_id:
			if it is NumberItem:
				var take: int = mini(needed, it.number)
				it.number -= take
				needed -= take
				if it.number <= 0:
					_remove_item_from_inventory(it, cur_slots)
					it.queue_free()
			else:
				needed -= 1
				var rescued: Array[Item] = []
				if it is Gear:
					for s_idx in range((it as Gear).slots.size()):
						var sub: Item = (it as Gear).slots[s_idx]
						if is_instance_valid(sub):
							rescued.append(sub)
						(it as Gear).slots[s_idx] = null
				_remove_item_from_inventory(it, cur_slots)
				it.queue_free()
				for sub_item in rescued:
					_give_or_drop_item(sub_item)
			if needed <= 0:
				break

func execute_craft_recipe(recipe: CraftingRecipe, _matched_items: Array[Item] = []) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_crafting()
	
	var cur_slots := get_current_equipment_slots()
	for comp in recipe.components:
		if comp.consumed:
			_consume_item_amount(comp.item_id, comp.quantitiy, cur_slots)
	
	var res_id := recipe.result_id
	var result_item := ItemCreator.create_item_from_id(res_id)
	if is_instance_valid(result_item):
		if result_item is NumberItem:
			result_item.number = recipe.result_quantity
		_give_or_drop_item(result_item)
	
	var p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
		p.inventory.update_inventory_ui()
	elif update_inventory_ui:
		update_inventory_ui.call()

func tear_into_rags(item: Item) -> void:
	if not is_instance_valid(item):
		return
	var rag_count := get_rag_count_for_item(item)
	
	if has_node("/root/AudioManager"):
		AudioManager.play_tear_fabric()
		
	var cur_slots := get_current_equipment_slots()
	if item is Gear:
		for sub in item.slots:
			if is_instance_valid(sub):
				_give_or_drop_item(sub)
		item.slots.clear()
		
	_remove_item_from_inventory(item, cur_slots)
	item.queue_free()
	
	var rag: NumberItem = ItemCreator.create_item_from_id(22) as NumberItem
	if is_instance_valid(rag):
		rag.number = rag_count
		_give_or_drop_item(rag)
		
	var p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
		p.inventory.update_inventory_ui()
	elif update_inventory_ui:
		update_inventory_ui.call()

func deploy_campfire(kit: NumberItem) -> void:
	if not is_instance_valid(kit):
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var fp := FireplaceScene.instantiate()
	fp.global_position = player.global_position + Vector2(24, 0)
	player.get_parent().add_child(fp)
	
	# Consume kit
	if kit.number > 1:
		kit.number -= 1
	else:
		_remove_item_from_inventory(kit, get_current_equipment_slots())
		kit.queue_free()
		
	if has_node("/root/AudioManager"):
		AudioManager.play_match_burn(fp.global_position)
	if update_inventory_ui:
		update_inventory_ui.call()

func deploy_tent(tent_item: Item) -> void:
	if not is_instance_valid(tent_item):
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var tent := CivilianTentScene.instantiate()
	tent.global_position = player.global_position + Vector2(0, -32)
	player.get_parent().add_child(tent)
	
	_remove_item_from_inventory(tent_item, get_current_equipment_slots())
	tent_item.queue_free()
	
	if has_node("/root/AudioManager"):
		AudioManager.play_tentpack()
	if update_inventory_ui:
		update_inventory_ui.call()

func _give_or_drop_item(item: Item) -> void:
	if not is_instance_valid(item):
		return
	var inv := get_player_inventory()
	var placed := false
	if is_instance_valid(inv):
		placed = inv.put_to_inventory(item, false)
	if not placed:
		var p = get_tree().get_first_node_in_group("player")
		if is_instance_valid(p):
			item.global_position = p.global_position + Vector2(randf_range(-16, 16), randf_range(10, 24))
			p.get_parent().add_child.call_deferred(item)

func _remove_item_from_inventory(item: Item, cur_slots: Array[Item]) -> void:
	var inv := get_player_inventory()
	for i in range(cur_slots.size()):
		if cur_slots[i] == item:
			cur_slots[i] = null
			if inv:
				inv.equipment_changed.emit(i, null)
				inv.slot_item_changed.emit(i, null)
			return
	for g in cur_slots:
		if is_instance_valid(g) and g is Gear:
			for s in range(g.slots.size()):
				if g.slots[s] == item:
					g.slots[s] = null
					if inv:
						inv.slot_item_changed.emit(inv.get_equipment_type(g), g)
					return

func get_all_inventory_items() -> Array[Item]:
	var items: Array[Item] = []
	var cur := get_current_equipment_slots()
	for idx in range(cur.size()):
		var slot: Item = cur[idx]
		if is_instance_valid(slot):
			# Index 0 is the invisible PlayerSlot pocket container (default id=0); never treat it as an item
			if idx != PlayerInventory.EquipmentType.PLAYER_SLOT:
				items.append(slot)
			if slot is Gear:
				for sub in slot.slots:
					if is_instance_valid(sub):
						items.append(sub)
	return items

func create_patch_options(tape: Item) -> Array[ItemAction]:
	var opts: Array[ItemAction] = []
	for it in get_all_inventory_items():
		if it != tape and (it is Gear or it.get_item_id() == 144) and it.durability < 100.0:
			opts.append(ItemAction.new("Patch %s (+20%% dur)" % str(it.get_item_name()), func() -> void:
				patch_gear(tape, it)
			))
	return opts

func create_scope_attach_options(scope: Item) -> Array[ItemAction]:
	var opts: Array[ItemAction] = []
	for it in get_all_inventory_items():
		if it is RangedWeapon and not is_instance_valid(it.scope):
			opts.append(ItemAction.new("Attach to %s" % str(it.get_item_name()), func() -> void:
				attach_scope_to_weapon(scope, it)
			))
	return opts

func create_silencer_attach_options(silencer: Item) -> Array[ItemAction]:
	var opts: Array[ItemAction] = []
	for it in get_all_inventory_items():
		if it is RangedWeapon and not is_instance_valid(it.silencer):
			opts.append(ItemAction.new("Attach Silencer to %s" % str(it.get_item_name()), func() -> void:
				attach_silencer_to_weapon(silencer, it)
			))
	return opts

func create_mod_attach_options(mod: Item) -> Array[ItemAction]:
	var opts: Array[ItemAction] = []
	for it in get_all_inventory_items():
		if it is RangedWeapon and not is_instance_valid(it.attachment):
			opts.append(ItemAction.new("Attach to %s" % str(it.get_item_name()), func() -> void:
				attach_mod_to_weapon(mod, it)
			))
	return opts

func create_hacksaw_options(saw: Item) -> Array[ItemAction]:
	var opts: Array[ItemAction] = []
	for it in get_all_inventory_items():
		if it is RangedWeapon:
			var id := it.get_item_id()
			if id == 172: # izh-43
				opts.append(ItemAction.new("Saw off IZh-43", func() -> void:
					saw_off_weapon(saw, it)
				))
			elif id == 181: # repeater
				opts.append(ItemAction.new("Saw off Repeater", func() -> void:
					saw_off_weapon(saw, it)
				))
			elif id == 178: # mosin
				opts.append(ItemAction.new("Saw off Mosin", func() -> void:
					saw_off_weapon(saw, it)
				))
	return opts

func create_cleaning_options(kit: Item) -> Array[ItemAction]:
	var opts: Array[ItemAction] = []
	for it in get_all_inventory_items():
		if it is RangedWeapon and it.durability < 100.0:
			opts.append(ItemAction.new("Clean %s (+35%% dur)" % str(it.get_item_name()), func() -> void:
				clean_weapon(kit, it)
			))
	return opts

func create_sewing_options(kit: Item) -> Array[ItemAction]:
	var opts: Array[ItemAction] = []
	for it in get_all_inventory_items():
		if it is Gear and it.durability < 100.0:
			opts.append(ItemAction.new("Repair %s (+35%% dur)" % str(it.get_item_name()), func() -> void:
				repair_gear(kit, it)
			))
	return opts

func attach_scope_to_weapon(scope_item: Item, weapon: RangedWeapon) -> void:
	if not is_instance_valid(scope_item) or not is_instance_valid(weapon):
		return
	_remove_item_from_inventory(scope_item, get_current_equipment_slots())
	weapon.attach_scope(scope_item)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_RELOAD_RIFLE)
	if update_inventory_ui:
		update_inventory_ui.call()

func detach_scope_from_weapon(weapon: RangedWeapon) -> void:
	if not is_instance_valid(weapon) or not is_instance_valid(weapon.scope):
		return
	var sc := weapon.detach_scope()
	_give_or_drop_item(sc)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_GEAR_DROP[0])
	if update_inventory_ui:
		update_inventory_ui.call()

func attach_silencer_to_weapon(silencer_item: Item, weapon: RangedWeapon) -> void:
	if not is_instance_valid(silencer_item) or not is_instance_valid(weapon):
		return
	_remove_item_from_inventory(silencer_item, get_current_equipment_slots())
	weapon.attach_silencer(silencer_item)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_RELOAD_RIFLE)
	if update_inventory_ui:
		update_inventory_ui.call()

func detach_silencer_from_weapon(weapon: RangedWeapon) -> void:
	if not is_instance_valid(weapon) or not is_instance_valid(weapon.silencer):
		return
	var sil := weapon.detach_silencer()
	_give_or_drop_item(sil)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_GEAR_DROP[0])
	if update_inventory_ui:
		update_inventory_ui.call()

func attach_mod_to_weapon(mod_item: Item, weapon: RangedWeapon) -> void:
	if not is_instance_valid(mod_item) or not is_instance_valid(weapon):
		return
	_remove_item_from_inventory(mod_item, get_current_equipment_slots())
	weapon.attach_attachment(mod_item)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_RELOAD_RIFLE)
	if update_inventory_ui:
		update_inventory_ui.call()

func detach_mod_from_weapon(weapon: RangedWeapon) -> void:
	if not is_instance_valid(weapon) or not is_instance_valid(weapon.attachment):
		return
	var a := weapon.detach_attachment()
	_give_or_drop_item(a)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_GEAR_DROP[0])
	if update_inventory_ui:
		update_inventory_ui.call()

func clean_weapon(kit: Item, weapon: RangedWeapon) -> void:
	if not is_instance_valid(kit) or not is_instance_valid(weapon):
		return
	weapon.durability = minf(100.0, weapon.durability + 35.0)
	var player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and "is_jammed" in player:
		player.is_jammed = false
	if kit is DurabilityItem:
		kit.durability = maxf(0.0, kit.durability - 34.0)
		if kit.durability <= 0.0:
			_remove_item_from_inventory(kit, get_current_equipment_slots())
			kit.queue_free()
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_RELOAD_RIFLE)
	if update_inventory_ui:
		update_inventory_ui.call()

func repair_gear(kit: Item, gear: Item) -> void:
	if not is_instance_valid(kit) or not is_instance_valid(gear):
		return
	gear.durability = minf(100.0, gear.durability + 35.0)
	if kit is DurabilityItem:
		kit.durability = maxf(0.0, kit.durability - 34.0)
		if kit.durability <= 0.0:
			_remove_item_from_inventory(kit, get_current_equipment_slots())
			kit.queue_free()
	if has_node("/root/AudioManager"):
		AudioManager.play_tear_fabric()
	if update_inventory_ui:
		update_inventory_ui.call()

func patch_gear(tape: Item, gear: Item) -> void:
	if not is_instance_valid(tape) or not is_instance_valid(gear):
		return
	gear.durability = minf(100.0, gear.durability + 20.0)
	if tape is NumberItem:
		tape.number -= 1
		if tape.number <= 0:
			_remove_item_from_inventory(tape, get_current_equipment_slots())
			tape.queue_free()
	else:
		_remove_item_from_inventory(tape, get_current_equipment_slots())
		tape.queue_free()
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_GEAR_PICK)
	if update_inventory_ui:
		update_inventory_ui.call()

func saw_off_weapon(saw: Item, weapon: RangedWeapon) -> void:
	if not is_instance_valid(saw) or not is_instance_valid(weapon):
		return
	var old_id := weapon.get_item_id()
	var new_id := 199
	if old_id == 172: # izh-43
		new_id = 199
	elif old_id == 181: # repeater
		new_id = 200
	elif old_id == 178: # mosin
		new_id = 201
	else:
		return
		
	var ammo_saved: NumberItem = weapon.eject()
	var rescued_mods: Array[Item] = []
	if is_instance_valid(weapon.scope):
		rescued_mods.append(weapon.detach_scope())
	if is_instance_valid(weapon.silencer):
		rescued_mods.append(weapon.detach_silencer())
	if is_instance_valid(weapon.attachment):
		rescued_mods.append(weapon.detach_attachment())

	var new_w := ItemCreator.create_item_from_id(new_id) as RangedWeapon
	if is_instance_valid(new_w):
		new_w.durability = weapon.durability
		if is_instance_valid(ammo_saved):
			new_w.reload(ammo_saved)
			if ammo_saved.number > 0:
				_give_or_drop_item(ammo_saved)
			else:
				ammo_saved.queue_free()
		_remove_item_from_inventory(weapon, get_current_equipment_slots())
		weapon.queue_free()
		_give_or_drop_item(new_w)
		for m in rescued_mods:
			_give_or_drop_item(m)
	
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_CRAFTING)
	if update_inventory_ui:
		update_inventory_ui.call()


func throw_grenade(item: Item) -> void:
	if not is_instance_valid(item):
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var grn := ThrownGrenadeScene.instantiate() as ThrownGrenade
	var aim_dir: Vector2 = player.direction_to_mouse() if player.has_method("direction_to_mouse") else Vector2.RIGHT
	if aim_dir.length_squared() < 0.01:
		aim_dir = player.last_direction if "last_direction" in player else Vector2.RIGHT
	player.get_parent().add_child(grn)
	grn.setup_throw(player.global_position, aim_dir, 260.0)
	
	if item is NumberItem and item.number > 1:
		item.number -= 1
	else:
		_remove_item_from_inventory(item, get_current_equipment_slots())
		item.queue_free()
	if update_inventory_ui:
		update_inventory_ui.call()

func throw_molotov(item: Item) -> void:
	if not is_instance_valid(item):
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var mol := ThrownMolotovScene.instantiate() as ThrownMolotov
	var target_pos := player.get_global_mouse_position()
	if player.global_position.distance_to(target_pos) > 280.0 or player.global_position.distance_to(target_pos) < 20.0:
		var dir: Vector2 = player.direction_to_mouse() if player.has_method("direction_to_mouse") else Vector2.RIGHT
		if dir.length_squared() < 0.01:
			dir = player.last_direction if "last_direction" in player else Vector2.RIGHT
		target_pos = player.global_position + (dir.normalized() * 200.0)
		
	player.get_parent().add_child(mol)
	mol.setup_throw(player.global_position, target_pos, 280.0)
	
	if item is NumberItem and item.number > 1:
		item.number -= 1
	else:
		_remove_item_from_inventory(item, get_current_equipment_slots())
		item.queue_free()
	if update_inventory_ui:
		update_inventory_ui.call()

func light_flare(item: Item) -> void:
	if not is_instance_valid(item):
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var flare := FlareEntityScene.instantiate()
	flare.global_position = player.global_position + Vector2(randf_range(-16, 16), 10)
	player.get_parent().add_child(flare)
	
	if item is NumberItem and item.number > 1:
		item.number -= 1
	else:
		_remove_item_from_inventory(item, get_current_equipment_slots())
		item.queue_free()
	if update_inventory_ui:
		update_inventory_ui.call()

func scan_radio(radio_item: Item) -> void:
	var cur_slots := get_current_equipment_slots()
	var battery: Item = null
	for it in get_all_inventory_items():
		if it.get_item_id() == 85: # battery
			battery = it
			break
			
	if not battery:
		if has_node("/root/EventBus"):
			EventBus.interaction_prompt_updated.emit("[Radio] Need Battery (id 85) to operate!")
		return
		
	if battery is NumberItem and battery.number > 1:
		battery.number -= 1
	elif battery is DurabilityItem:
		battery.durability = maxf(0.0, battery.durability - 50.0)
		if battery.durability <= 0.0:
			_remove_item_from_inventory(battery, cur_slots)
			battery.queue_free()
	else:
		_remove_item_from_inventory(battery, cur_slots)
		battery.queue_free()
		
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_RELOAD_RIFLE)
		
	var events := get_tree().get_nodes_in_group("world_events") + get_tree().get_nodes_in_group("survivors")
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	var nearest_pos := Vector2.ZERO
	var min_dist := INF
	if is_instance_valid(player):
		for ev in events:
			if is_instance_valid(ev) and ev is Node2D:
				var d := player.global_position.distance_to(ev.global_position)
				if d < min_dist:
					min_dist = d
					nearest_pos = ev.global_position
					
	if min_dist < INF:
		EventBus.interaction_prompt_updated.emit("[Radio] Signal detected at (X: %d, Y: %d)!" % [int(nearest_pos.x), int(nearest_pos.y)])
	else:
		EventBus.interaction_prompt_updated.emit("[Radio] Scanning... Only static noise in this sector.")
	if update_inventory_ui:
		update_inventory_ui.call()

func fish_at_water(rod: Item) -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var ground := get_tree().get_root().find_child("Ground", true, false)
	var near_water := false
	if is_instance_valid(ground) and ground.has_method("is_water_at"):
		if ground.is_water_at(player.global_position):
			near_water = true
		else:
			for ang_i in range(8):
				var offset := Vector2.from_angle(ang_i * (TAU / 8.0)) * 96.0
				if ground.is_water_at(player.global_position + offset):
					near_water = true
					break
	else:
		near_water = true
	if not near_water:
		EventBus.status_message_announced.emit("You must be near a lake or coastline to fish!")
		return
		
	if rod is DurabilityItem:
		rod.durability = maxf(0.0, rod.durability - 15.0)
		if rod.durability <= 0.0:
			_remove_item_from_inventory(rod, get_current_equipment_slots())
			rod.queue_free()
			
	var fish_id := 72 if randf() < 0.65 else 73
	var fish := ItemCreator.create_item_from_id(fish_id)
	if is_instance_valid(fish):
		_give_or_drop_item(fish)
		EventBus.status_message_announced.emit("Caught a fresh %s!" % str(fish.get_item_name()))
		
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_GEAR_PICK)
	if update_inventory_ui:
		update_inventory_ui.call()

func plant_seeds(seed_item: Item, crop: int) -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var garden := GardenPlotScene.instantiate() as GardenPlot
	garden.global_position = player.global_position + Vector2(24, 0)
	garden.setup_crop(crop as GardenPlot.CropType)
	player.get_parent().add_child(garden)
	
	_remove_item_from_inventory(seed_item, get_current_equipment_slots())
	seed_item.queue_free()
	
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_CRAFTING)
	if update_inventory_ui:
		update_inventory_ui.call()


func deploy_bear_trap(trap_item: Item) -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var trap := BearTrapScene.instantiate() as BearTrap
	trap.global_position = player.global_position + Vector2(16, 0)
	player.get_parent().add_child(trap)
	
	if trap_item is NumberItem:
		trap_item.number -= 1
		if trap_item.number <= 0:
			_remove_item_from_inventory(trap_item, get_current_equipment_slots())
			trap_item.queue_free()
	else:
		_remove_item_from_inventory(trap_item, get_current_equipment_slots())
		trap_item.queue_free()
		
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_CRAFTING)
	if update_inventory_ui:
		update_inventory_ui.call()


func arm_landmine(mine_item: Item) -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var mine := LandmineScene.instantiate() as LandmineEntity
	mine.global_position = player.global_position + Vector2(16, 0)
	player.get_parent().add_child(mine)
	
	if mine_item is NumberItem:
		mine_item.number -= 1
		if mine_item.number <= 0:
			_remove_item_from_inventory(mine_item, get_current_equipment_slots())
			mine_item.queue_free()
	else:
		_remove_item_from_inventory(mine_item, get_current_equipment_slots())
		mine_item.queue_free()
		
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_CRAFTING)
	if update_inventory_ui:
		update_inventory_ui.call()


func deploy_barbed_wire(wire_item: Item) -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var wire := BarbedWireScene.instantiate() as BarbedWireEntity
	wire.global_position = player.global_position + Vector2(16, 0)
	player.get_parent().add_child(wire)
	
	if wire_item is NumberItem:
		wire_item.number -= 1
		if wire_item.number <= 0:
			_remove_item_from_inventory(wire_item, get_current_equipment_slots())
			wire_item.queue_free()
	else:
		_remove_item_from_inventory(wire_item, get_current_equipment_slots())
		wire_item.queue_free()
		
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_CRAFTING)
	if update_inventory_ui:
		update_inventory_ui.call()


func locate_extraction_boat(_card_item: Item) -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var boat := get_tree().get_first_node_in_group("extraction_boat") as Node2D
	if not is_instance_valid(boat):
		var boats = get_tree().get_nodes_in_group("extraction_boat")
		if not boats.is_empty():
			boat = boats[0] as Node2D
	
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_PAD_PAGE)
		
	if is_instance_valid(boat):
		var diff := boat.global_position - player.global_position
		var dist_px := diff.length()
		var dist_m := int(dist_px / 10.0)
		
		var dir_str := "North"
		var angle := diff.angle()
		if angle >= -PI * 0.125 and angle < PI * 0.125:
			dir_str = "East"
		elif angle >= PI * 0.125 and angle < PI * 0.375:
			dir_str = "South-East"
		elif angle >= PI * 0.375 and angle < PI * 0.625:
			dir_str = "South"
		elif angle >= PI * 0.625 and angle < PI * 0.875:
			dir_str = "South-West"
		elif angle >= -PI * 0.375 and angle < -PI * 0.125:
			dir_str = "North-East"
		elif angle >= -PI * 0.625 and angle < -PI * 0.375:
			dir_str = "North"
		elif angle >= -PI * 0.875 and angle < -PI * 0.625:
			dir_str = "North-West"
		else:
			dir_str = "West"
			
		EventBus.status_message_announced.emit(
			"ID KEYCARD ACTIVE: Coastal Extraction Boat is %d meters %s! Reach it to evacuate with your gear." % [dist_m, dir_str]
		)
	else:
		EventBus.status_message_announced.emit("ID KEYCARD ACTIVE: Coastal boat beacon signal lost. Search along island coastline!")

func deploy_wood_barricade(plank_item: Item) -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player):
		return
	var BarricadeScene := load("res://scenes/environment/wood_barricade.tscn") as PackedScene
	if not BarricadeScene:
		return
	var barr = BarricadeScene.instantiate()
	var offset: Vector2 = player.last_direction * 36.0
	if offset == Vector2.ZERO: offset = Vector2(0, 32)
	barr.global_position = player.global_position + offset
	player.get_parent().add_child(barr)
	
	if plank_item is NumberItem:
		plank_item.number -= 1
		if plank_item.number <= 0:
			_remove_item_from_inventory(plank_item, get_current_equipment_slots())
			plank_item.queue_free()
	else:
		_remove_item_from_inventory(plank_item, get_current_equipment_slots())
		plank_item.queue_free()
		
	if has_node("/root/AudioManager"):
		var wood_sfx := load("res://asset/media/action/wood_2.ogg") as AudioStream
		if wood_sfx:
			AudioManager.play_ui(wood_sfx)
	EventBus.status_message_announced.emit("Constructed wooden fortification barricade!")
	if update_inventory_ui:
		update_inventory_ui.call()

func _find_nearby_unbarricaded_door(pos: Vector2, max_dist: float) -> Node:
	var doors := get_tree().get_nodes_in_group("doors")
	var best_door: Node = null
	var best_dist := max_dist
	for d in doors:
		if is_instance_valid(d) and "is_barricaded" in d and not d.is_barricaded:
			var dist := pos.distance_to(d.global_position)
			if dist < best_dist:
				best_dist = dist
				best_door = d
	return best_door

func barricade_nearby_door(door: Node, _plank_item: Item) -> void:
	if not is_instance_valid(door):
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if door.has_method("barricade"):
		door.barricade(player)
	if update_inventory_ui:
		update_inventory_ui.call()

func _find_nearby_vehicle(pos: Vector2, max_dist: float) -> Node:
	for v in get_tree().get_nodes_in_group("vehicles"):
		if is_instance_valid(v) and v is Node2D and pos.distance_to(v.global_position) <= max_dist:
			return v
	return null

func refuel_nearby_vehicle(vehicle: Node, gas_item: Item) -> void:
	if not is_instance_valid(vehicle) or not is_instance_valid(gas_item):
		return
	if vehicle.has_method("refuel"):
		vehicle.refuel(40.0)
	if gas_item is NumberItem and gas_item.number > 1:
		gas_item.number -= 1
	else:
		_remove_item_from_inventory(gas_item, get_current_equipment_slots())
		gas_item.queue_free()
	if update_inventory_ui:
		update_inventory_ui.call()

func repair_nearby_vehicle(vehicle: Node, toolbox_item: Item) -> void:
	if not is_instance_valid(vehicle) or not is_instance_valid(toolbox_item):
		return
	if vehicle.has_method("repair"):
		vehicle.repair(40.0)
	if toolbox_item is DurabilityItem:
		toolbox_item.durability = maxf(0.0, toolbox_item.durability - 35.0)
		if toolbox_item.durability <= 0.0:
			_remove_item_from_inventory(toolbox_item, get_current_equipment_slots())
			toolbox_item.queue_free()
	elif toolbox_item is NumberItem and toolbox_item.number > 1:
		toolbox_item.number -= 1
	else:
		_remove_item_from_inventory(toolbox_item, get_current_equipment_slots())
		toolbox_item.queue_free()
	if update_inventory_ui:
		update_inventory_ui.call()

func _is_near_fireplace(pos: Vector2, max_dist: float) -> bool:
	for fp in get_tree().get_nodes_in_group("fireplaces"):
		if is_instance_valid(fp) and fp is Node2D and pos.distance_to(fp.global_position) <= max_dist:
			return true
	return false

func purify_water_at_fire(water_item: Item) -> void:
	if not is_instance_valid(water_item):
		return
	PlayerStatus.temperature = minf(100.0, PlayerStatus.temperature + 12.0)
	PlayerStatus.thirst = minf(100.0, PlayerStatus.thirst + 30.0)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_DRINK_CANTEEN)
	EventBus.status_message_announced.emit("Boiled & purified water at campfire (+30 Thirst, +12 Warmth).")
