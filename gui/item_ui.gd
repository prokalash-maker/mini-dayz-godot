extends 'res://gui/inventory_card.gd'

class_name ItemUI


signal pick_pile_item_slotted
signal item_clicked



const EQUIPMENT_TYPE = PlayerInventory.EquipmentType
const NUMBER_FORMAT = '%d'
const ATLAS_REGION = Rect2(0, 320, 32, 32)
const MAIN_WEAPON_TEXTURE := preload('res://asset/images/equipment/weapon/main/gui_main_weapon.png')
const PISTOL_TEXTURE := preload('res://asset/images/equipment/weapon/pistol/gui_pistol.png')
const MELEE_WEAPON_TEXTURE := preload('res://asset/images/equipment/weapon/melee/gui_melee.png')


var owning_gear_equipment_type: PlayerInventory.EquipmentType
@export
var atlas_texture:= preload('res://asset/images/item/gui_slot_item.png')
@export
var atlas_texture_id_offset := 0
@export
var column_number := 5
@export
var icon_size := Vector2(32, 32)
@export
var can_drop_item_list:Array[GDScript] = [NumberItem, Craft, Knife]
@onready
var icon := $Icon
@onready
var number_or_durability := $Info/NumberOrDurability


var _click_start_pos: Vector2 = Vector2.ZERO

func _ready():
	focus_mode = Control.FOCUS_ALL
	var atlas := AtlasTexture.new()
	icon.texture = atlas
	atlas.atlas = atlas_texture

func update_item_ui(item: Item) -> void:
	if not is_instance_valid(item):
		change_ui_visible(false)
		return
	item_id = item.get_instance_id()
	if item is Knife:
		update_general_ui(item, -67)
	elif item.get_item_id() == 202: # Keycard
		_update_custom_texture_ui(item)
	elif item is MeleeWeapon:
		_update_equipment_atlas_ui(item, MELEE_WEAPON_TEXTURE, 7, -151, Vector2(44, 44))
	elif item is Pistol:
		_update_equipment_atlas_ui(item, PISTOL_TEXTURE, 4, -190, Vector2(82, 82))
	elif item is MainWeapon:
		_update_equipment_atlas_ui(item, MAIN_WEAPON_TEXTURE, 5, -165, Vector2(68, 185))
	elif item is Gear:
		_update_gear_icon_ui(item)
	elif item.get_item_id() >= 100 and item.resource and item.resource.texture:
		_update_custom_texture_ui(item)
	else:
		update_general_ui(item)
	change_ui_visible(true)

func _update_custom_texture_ui(item: Item) -> void:
	if not (icon.texture is AtlasTexture):
		icon.texture = AtlasTexture.new()
	var res = item.get_resource()
	if is_instance_valid(res) and "texture" in res and res.texture:
		icon.texture.atlas = res.texture
		icon.texture.region = Rect2(Vector2.ZERO, res.texture.get_size())
	else:
		update_general_ui(item)
	_update_labels(item)

func _update_gear_icon_ui(gear: Gear) -> void:
	if not (icon.texture is AtlasTexture):
		icon.texture = AtlasTexture.new()
	var res = gear.get_resource()
	if is_instance_valid(res) and res.texture:
		icon.texture.atlas = res.texture
		icon.texture.region = ATLAS_REGION
	else:
		update_general_ui(gear)
	_update_labels(gear)

func _update_equipment_atlas_ui(item: Item, atlas_tex: Texture2D, cols: int, offset: int, sz: Vector2) -> void:
	if not (icon.texture is AtlasTexture):
		icon.texture = AtlasTexture.new()
	icon.texture.atlas = atlas_tex
	var idx := item.get_item_id() + offset
	icon.texture.region = Rect2(
		(idx % cols) * sz.x,
		int(idx / cols) * sz.y,
		sz.x,
		sz.y
	)
	_update_labels(item)

func update_general_ui(item: Item, offset: int = 0) -> void:
	if not (icon.texture is AtlasTexture):
		icon.texture = AtlasTexture.new()
	icon.texture.atlas = atlas_texture
	var index := item.get_item_id() + offset
	icon.texture.region = Rect2(
		(index + atlas_texture_id_offset) % column_number * icon_size.x,
		int((index + atlas_texture_id_offset) / column_number) * icon_size.y,
		icon_size.x,
		icon_size.y)
	_update_labels(item)

func _update_labels(item: Item) -> void:
	var label_text: String
	if item is NumberItem:
		label_text = NUMBER_FORMAT % item.number
	else:
		label_text = (NUMBER_FORMAT + '%%') % item.durability
	number_or_durability.text = label_text
	if item is RangedWeapon:
		$Info/BulletNumber.text = NUMBER_FORMAT % item.get_round_count()
		$Info/BulletNumber.visible = true
	elif has_node("Info/BulletNumber"):
		$Info/BulletNumber.visible = false

func change_ui_visible(visible: bool) -> void:
	has_data = visible
	icon.visible = visible
	$Info.visible = visible

func _get_drag_data(at_position):
	if has_data:
		var rect := TextureRect.new()
		rect.texture = icon.texture
		set_drag_preview(rect)
		return self
	return null

func _can_drop_data(at_position, ui):
	if ui is PickPileItemUI:
		return not has_data and (ui.equipment_type == EQUIPMENT_TYPE.SIMPLE_ITEM or ui.equipment_type == EQUIPMENT_TYPE.MELEE_WEAPON)
	if not is_instance_valid(ui) or not ("item_id" in ui):
		return false
	if has_data:
		var target := instance_from_id(item_id) as Item
		var source := instance_from_id(ui.item_id) as Item
		if is_instance_valid(target) and is_instance_valid(source):
			# Weapon and Ammo
			if target is RangedWeapon and source is NumberItem:
				return true
			if source is RangedWeapon and target is NumberItem:
				return true
			# Stacking matching number items
			if target is NumberItem and source is NumberItem and target.get_item_id() == source.get_item_id():
				return true
			# Crafting recipes check
			if not ItemActionTable.get_recipes(target, source).is_empty():
				return true
	return ui.equipment_type == EQUIPMENT_TYPE.SIMPLE_ITEM or not has_data \
		and ui.equipment_type == EQUIPMENT_TYPE.MELEE_WEAPON \
		and instance_from_id(ui.item_id) is Knife

func _drop_data(at_position, ui):
	if ui is PickPileItemUI:
		pick_pile_item_slotted.emit(owning_gear_equipment_type, get_index(), ui.item_id)
	elif ui != self:
		item_ui_dropped.emit(self, ui)

func _gui_input(event):
	if not has_data or self is PickPileItemUI:
		return
	var item := instance_from_id(item_id) as Item
	if not is_instance_valid(item):
		return
	if event.is_action_pressed("ui_accept"):
		item_clicked.emit(get_instance_id(), global_position + size * 0.5, item.get_item_name(), \
			ItemActionTable.create_options(item))
		accept_event()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
			item_clicked.emit(get_instance_id(), get_global_mouse_position(), item.get_item_name(), \
				ItemActionTable.create_options(item))
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.double_click:
				_handle_double_click(item)
				accept_event()
				return
			elif event.is_pressed():
				_click_start_pos = event.position
			else:
				if event.position.distance_to(_click_start_pos) < 8.0:
					item_clicked.emit(get_instance_id(), get_global_mouse_position(), item.get_item_name(), \
						ItemActionTable.create_options(item))
					accept_event()

func _handle_double_click(item: Item) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player):
		return
	var inv: PlayerInventory = player.inventory if "inventory" in player else null
	if not is_instance_valid(inv):
		return

	# 1. Ammo double-click: Auto load into active or best matching ranged weapon
	if item is NumberItem and item.get_item_id() in range(13):
		var target_gun: RangedWeapon = null
		var main_w = inv.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] if inv.equipment_slots.size() > PlayerInventory.EquipmentType.MAIN_WEAPON else null
		var sidearm = inv.equipment_slots[PlayerInventory.EquipmentType.PISTOL] if inv.equipment_slots.size() > PlayerInventory.EquipmentType.PISTOL else null
		if is_instance_valid(main_w) and main_w is RangedWeapon:
			var res: RangedWeaponResource = main_w.get_resource()
			if res and res.ammo_type.has(item.get_item_id()) and main_w.get_round_count() < res.mag_size:
				target_gun = main_w
		if not target_gun and is_instance_valid(sidearm) and sidearm is RangedWeapon:
			var res: RangedWeaponResource = sidearm.get_resource()
			if res and res.ammo_type.has(item.get_item_id()) and sidearm.get_round_count() < res.mag_size:
				target_gun = sidearm
		if not target_gun:
			for g in inv.equipment_slots:
				if is_instance_valid(g) and g is Gear:
					for sub in g.slots:
						if is_instance_valid(sub) and sub is RangedWeapon:
							var res: RangedWeaponResource = sub.get_resource()
							if res and res.ammo_type.has(item.get_item_id()) and sub.get_round_count() < res.mag_size:
								target_gun = sub
								break
				if target_gun:
					break
		if target_gun:
			ItemActionTable.weapon_reload.call(target_gun, item)
			return

	# 2. Consumable (Food, Drink, Medical) double-click
	if item is NumberItem:
		var m_id := item.get_item_id()
		if m_id in [22, 23]:
			if SurvivalSystem.instance:
				SurvivalSystem.instance.use_item(item)
			else:
				PlayerStatus.is_bleeding = false
				item.number -= 1
			if has_node("/root/AudioManager"):
				AudioManager.play_consume("bandage")
			inv.update_inventory_ui()
			return
		elif m_id in [24, 25]:
			if SurvivalSystem.instance:
				SurvivalSystem.instance.use_item(item)
			else:
				PlayerStatus.is_sick = false
				item.number -= 1
			if has_node("/root/AudioManager"):
				AudioManager.play_consume("vitamins")
			inv.update_inventory_ui()
			return
		elif item.get_resource() is StatusItemResource:
			var res := item.get_resource() as StatusItemResource
			if SurvivalSystem.instance:
				SurvivalSystem.instance.use_item(item)
			else:
				PlayerStatus.health += res.health
				PlayerStatus.hunger += res.hunger
				PlayerStatus.thirst += res.drink
				PlayerStatus.temperature += res.heat
				item.number -= 1
			if has_node("/root/AudioManager"):
				if m_id in [80, 81]:
					AudioManager.play_consume("bandage")
				elif m_id == 84:
					AudioManager.play_consume("vitamins")
				elif res.drink > 0:
					AudioManager.play_consume("drink")
				else:
					AudioManager.play_consume("food")
			inv.update_inventory_ui()
			return

	# 3. Equipment double-click: equip if in bag, unequip if equipped
	if item.is_equipment():
		if item in inv.equipment_slots:
			inv.unequip_item(item)
		else:
			inv.equip_item_from_inventory(item)
		return
