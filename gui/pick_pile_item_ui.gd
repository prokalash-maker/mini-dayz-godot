extends ItemUI

class_name PickPileItemUI


const LABEL_OFFSET := 7
const SLOT_ITEM_TEXTURE := preload('res://asset/images/item/gui_slot_item.png')


@onready
var name_label := $Name


func update_item_ui(item: Item) -> void:
	if not is_instance_valid(item) or not item.resource:
		change_ui_visible(false)
		return
	item_id = item.get_instance_id()
	equipment_type = get_equipment_type(item)
	
	super.update_item_ui(item)
	
	if item is MainWeapon:
		icon.rotation_degrees = 45
	else:
		icon.rotation_degrees = 0

	name_label.text = item.resource.item_name
	if name_label.get_line_count() > 1:
		number_or_durability.position.y += LABEL_OFFSET

func get_equipment_type(item: Item) -> PlayerInventory.EquipmentType:
	if not is_instance_valid(item) or not item.resource:
		return PlayerInventory.EquipmentType.SIMPLE_ITEM
	if item is Gear:
		return (item.resource.type + 1) as PlayerInventory.EquipmentType
	if item is MainWeapon:
		return PlayerInventory.EquipmentType.MAIN_WEAPON
	if item is Pistol:
		return PlayerInventory.EquipmentType.PISTOL
	if item is MeleeWeapon or item is Knife:
		return PlayerInventory.EquipmentType.MELEE_WEAPON
	return PlayerInventory.EquipmentType.SIMPLE_ITEM

func change_atlas_data(col_number: int, id_offset: int, icon_size: Vector2, texture: Texture2D) -> void:
	column_number = col_number
	self.icon_size = icon_size
	atlas_texture_id_offset = id_offset
	atlas_texture = texture
	if not (icon.texture is AtlasTexture):
		icon.texture = AtlasTexture.new()
	icon.texture.atlas = texture

func _gui_input(event):
	if not has_data:
		return
	var item := instance_from_id(item_id) as Item
	if not is_instance_valid(item):
		return
		
	var player = get_tree().get_first_node_in_group("player")
	var inv: PlayerInventory = player.inventory if is_instance_valid(player) and "inventory" in player else null
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.is_pressed():
				_click_start_pos = event.position
			else:
				if event.position.distance_to(_click_start_pos) < 8.0:
					_pick_up_item(item, inv)
					accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
			var options: Array[ItemActionTable.ItemAction] = []
			options.append(ItemActionTable.ItemAction.new("Pick Up / Подобрать", func():
				_pick_up_item(item, inv)
			))
			if item.is_equipment():
				options.append(ItemActionTable.ItemAction.new("Equip / Экипировать", func():
					if inv:
						inv.equip_item_from_inventory(item)
						queue_free()
				))
			item_clicked.emit(get_instance_id(), get_global_mouse_position(), item.get_item_name(), options)
			accept_event()

func _pick_up_item(item: Item, inv: PlayerInventory) -> void:
	if not is_instance_valid(item) or not is_instance_valid(inv):
		return
	var success := inv.put_to_inventory(item, true)
	if success:
		queue_free()
	else:
		EventBus.status_message_announced.emit("Inventory is Full! / Инвентарь полон!")
