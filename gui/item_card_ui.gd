extends ItemUI

class_name ItemCardUI


func update_item_ui(item: Item) -> void:
	if not is_instance_valid(item):
		change_ui_visible(false)
		return
	item_id = item.get_instance_id()
	if item is Gear:
		update_helmet_ui(item)
	else:
		update_general_ui(item)
	change_ui_visible(true)

func update_helmet_ui(gear: Gear) -> void:
	icon.texture.atlas = gear.get_resource().texture
	icon.texture.region = ATLAS_REGION
	number_or_durability.text = (NUMBER_FORMAT + '%%') % gear.durability

func change_ui_visible(visible: bool) -> void:
	has_data = visible
	self.visible = visible

func _can_drop_data(at_position, ui) -> bool:
	if not is_instance_valid(ui) or not ("item_id" in ui):
		return false
	var source := instance_from_id(ui.item_id) as Item
	if not is_instance_valid(source):
		return false
		
	# 1. Ammo onto equipped RangedWeapon
	if has_data:
		var target := instance_from_id(item_id) as Item
		if target is RangedWeapon and source is NumberItem:
			var res: RangedWeaponResource = target.get_resource()
			if res and res.ammo_type.has(source.get_item_id()) and target.get_round_count() < res.mag_size:
				return true
				
	# 2. Weapon / Gear equipping into this card's equipment type
	if equipment_type == PlayerInventory.EquipmentType.MAIN_WEAPON and source is MainWeapon:
		return true
	if equipment_type == PlayerInventory.EquipmentType.PISTOL and source is Pistol:
		return true
	if equipment_type == PlayerInventory.EquipmentType.MELEE_WEAPON and (source is Knife or source is MeleeWeapon):
		return true
	if equipment_type == PlayerInventory.EquipmentType.HELMET and source is Gear and source.resource.type == GearResource.GearType.HELMET:
		return true
		
	return false

func _drop_data(at_position, ui) -> void:
	if not is_instance_valid(ui) or not ("item_id" in ui):
		return
	var source := instance_from_id(ui.item_id) as Item
	if not is_instance_valid(source):
		return
		
	var player = get_tree().get_first_node_in_group("player")
	var inv: PlayerInventory = player.inventory if is_instance_valid(player) and "inventory" in player else null
	
	if has_data:
		var target := instance_from_id(item_id) as Item
		if target is RangedWeapon and source is NumberItem:
			ItemActionTable.weapon_reload.call(target, source)
			update_general_ui(target)
			if inv:
				inv.update_inventory_ui()
			return
			
	# Equipping weapon or helmet into slot
	if inv:
		inv.equip_item_from_inventory(source)
