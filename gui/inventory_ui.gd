extends Control


signal item_dropped
signal equipment_changed
signal knife_dropped
signal item_index_changed


const EQUIPMENT_TYPE = PlayerInventory.EquipmentType
const PickPileUI = preload('res://gui/pick_pile_item_ui.tscn')
const GEAR_TYPES = [
		PlayerInventory.EquipmentType.PLAYER_SLOT,
		PlayerInventory.EquipmentType.CLOTHES,
		PlayerInventory.EquipmentType.PANTS,
		PlayerInventory.EquipmentType.VEST,
		PlayerInventory.EquipmentType.BACKPACK,
	]


var pick_pile_ui_dict = {}
@onready
var item_menu := preload('res://gui/item_ui_menu.tscn').instantiate() as TextureRect
@onready
var player_slot := %PlayerSlot as GearUI
@onready
var clothes_card := %ClothesCard as GearUI
@onready
var pants_card := %PantsCard as GearUI
@onready
var vest_card := %VestCard as GearUI
@onready
var backpack_card := %BackpackCard as GearUI
@onready
var helmet_card_card := %HelmetCard as ItemCardUI
@onready
var main_wepaon_card := %MainWeaponCard as ItemCardUI
@onready
var pistol_card := %PistolCard as ItemCardUI
@onready
var melee_weapon_card := %MeleeWeaponCard as ItemCardUI
@onready
var pick_pile_item_ui := %PickPileItems
@onready
var equip_area := %EquipArea.get_global_rect() as Rect2
@onready
var knife_equip_area := %MeleeWeaponCard.get_global_rect() as Rect2

var player_ref: Player = null

func _ready():
	clothes_card.visible = false
	pants_card.visible = false
	vest_card.visible = false
	backpack_card.visible = false
	helmet_card_card.visible = false
	main_wepaon_card.visible = false
	pistol_card.visible = false
	melee_weapon_card.visible = false
	%SplitItemDialog.visible = false
	if has_node("%CraftingDialog"):
		%CraftingDialog.visible = false
	if has_node("%CraftButton"):
		%CraftButton.pressed.connect(func():
			if has_node("%CraftingDialog"):
				%CraftingDialog.show_dialog()
		)
	EventBus.toggle_inventory.connect(toggle_inventory)

func _exit_tree() -> void:
	if EventBus.toggle_inventory.is_connected(toggle_inventory):
		EventBus.toggle_inventory.disconnect(toggle_inventory)

func setup(player: Player) -> void:
	player_ref = player
	var inventory := player.inventory
	item_dropped.connect(inventory.drop_item)
	knife_dropped.connect(inventory.ui_equip_knife)
	item_index_changed.connect(inventory.ui_swap_item)
	%SplitItemDialog.item_splitted.connect(inventory.ui_split_item)
	equipment_changed.connect(inventory.ui_equip_item)
	ItemActionTable.setup(inventory, show_spin_box)
	inventory.slot_item_changed.connect(update_inventory_ui)
	
	# Initial UI refresh for all currently equipped items (starter gear, clothes, weapons)
	for i in range(inventory.equipment_slots.size()):
		var equipped_item: Item = inventory.equipment_slots[i]
		if is_instance_valid(equipped_item):
			update_inventory_ui(i, equipped_item)
	
	var detection_area := player.detection_area
	detection_area.area_entered.connect(_add_pick_pile_item)
	detection_area.area_exited.connect(func(area: Area2D) -> void:
		if not is_instance_valid(area):
			return
		var id := area.get_instance_id()
		if pick_pile_ui_dict.has(id):
			var ui = pick_pile_ui_dict[id]
			if is_instance_valid(ui):
				ui.queue_free()
			pick_pile_ui_dict.erase(id)
	)
	
	for item_ui in get_tree().get_nodes_in_group('item_ui_group'):
		item_ui.pick_pile_item_slotted.connect(_on_pick_pile_item_slotted)
		item_ui.item_clicked.connect(toggle_item_menu)
		item_ui.item_ui_dropped.connect(handle_item_ui_dropped)
	
	for item_card in get_tree().get_nodes_in_group('item_cards'):
		item_card.item_clicked.connect(toggle_item_menu)
	
	%BackpackCard.item_ui_dropped.connect(handle_item_ui_dropped)
	
	item_menu.visible = false
	add_child(item_menu)

func _add_pick_pile_item(area: Area2D) -> void:
	if not is_instance_valid(area) or not area is InteractionArea:
		return
	if area.owner_type != InteractionArea.OwnerType.ITEM:
		return
	var area_id := area.get_instance_id()
	if pick_pile_ui_dict.has(area_id) and is_instance_valid(pick_pile_ui_dict[area_id]):
		return
		
	var item: Item = null
	if area.has_meta("item") and is_instance_valid(area.get_meta("item")):
		item = area.get_meta("item")
	elif is_instance_valid(area.owner) and area.owner is Item:
		item = area.owner as Item
	elif is_instance_valid(area.get_parent()) and area.get_parent() is Item:
		item = area.get_parent() as Item
		
	if not is_instance_valid(item):
		return
		
	var ui := PickPileUI.instantiate()
	pick_pile_item_ui.add_child(ui)
	ui.update_item_ui(item)
	ui.focus_mode = Control.FOCUS_ALL
	ui.item_clicked.connect(toggle_item_menu)
	pick_pile_ui_dict[area_id] = ui

func refresh_pick_pile() -> void:
	for area_id in pick_pile_ui_dict.keys():
		var ui = pick_pile_ui_dict[area_id]
		var area = instance_from_id(area_id)
		if not is_instance_valid(area) or not is_instance_valid(ui):
			if is_instance_valid(ui):
				ui.queue_free()
			pick_pile_ui_dict.erase(area_id)
			
	if not is_instance_valid(player_ref):
		return
	var det: Area2D = player_ref.detection_area if "detection_area" in player_ref else null
	if is_instance_valid(det):
		for area in det.get_overlapping_areas():
			_add_pick_pile_item(area)

func _on_pick_pile_item_slotted(type: int, index: int, item_id: int) -> void:
	if not is_instance_valid(player_ref) or not is_instance_valid(player_ref.inventory):
		return
	player_ref.inventory.ui_put_item_to_slot(type, index, item_id)
	for id in pick_pile_ui_dict.keys():
		var ui = pick_pile_ui_dict[id]
		if is_instance_valid(ui) and ui.item_id == item_id:
			ui.queue_free()
			pick_pile_ui_dict.erase(id)
			break

func update_inventory_ui(equipment_type: int, item: Item) -> void:
	match equipment_type:
		EQUIPMENT_TYPE.PLAYER_SLOT:
			player_slot.update_gear_ui(item)
		EQUIPMENT_TYPE.CLOTHES:
			clothes_card.update_gear_ui(item)
		EQUIPMENT_TYPE.PANTS:
			pants_card.update_gear_ui(item)
		EQUIPMENT_TYPE.VEST:
			vest_card.update_gear_ui(item)
		EQUIPMENT_TYPE.BACKPACK:
			backpack_card.update_gear_ui(item)
		EQUIPMENT_TYPE.HELMET:
			helmet_card_card.update_item_ui(item)
		EQUIPMENT_TYPE.MAIN_WEAPON:
			main_wepaon_card.update_item_ui(item)
		EQUIPMENT_TYPE.PISTOL:
			pistol_card.update_item_ui(item)
		EQUIPMENT_TYPE.MELEE_WEAPON:
			melee_weapon_card.update_item_ui(item)

func _get_equip_area() -> Rect2:
	return %EquipArea.get_global_rect() if has_node("%EquipArea") else equip_area

func _get_knife_equip_area() -> Rect2:
	return %MeleeWeaponCard.get_global_rect() if has_node("%MeleeWeaponCard") else knife_equip_area

func _can_drop_data(at_position, ui):
	var e_rect := _get_equip_area()
	var k_rect := _get_knife_equip_area()
	return (ui is PickPileItemUI and ui.equipment_type != PlayerInventory.EquipmentType.SIMPLE_ITEM) \
		or not e_rect.has_point(at_position) \
		or not ui is GearUI and k_rect.has_point(at_position) and instance_from_id(ui.item_id) is Knife

func _drop_data(at_position, ui):
	var e_rect := _get_equip_area()
	var k_rect := _get_knife_equip_area()
	if ui is PickPileItemUI and ui.equipment_type != PlayerInventory.EquipmentType.SIMPLE_ITEM \
		and e_rect.has_point(at_position):
		equipment_changed.emit(ui.equipment_type, ui.item_id)
		return
	if k_rect.has_point(at_position) and instance_from_id(ui.item_id) is Knife:
		var index := ui.get_index() if not ui is PickPileItemUI else -1 as int
		knife_dropped.emit(ui.item_id, ui.owning_gear_equipment_type, index)
		return
	if not ui is PickPileItemUI:
		var slot_index: int
		var type: PlayerInventory.EquipmentType
		if is_slot_item_ui(ui):
			slot_index = ui.get_index()
			type = ui.owning_gear_equipment_type
		else:
			slot_index = -1
			type = ui.equipment_type
		item_dropped.emit(type, slot_index, true)
		call_deferred("refresh_pick_pile")

func handle_item_ui_dropped(ui_replaced, ui_from) -> void:
	if ui_replaced.has_data and is_instance_valid(ui_from):
		var target_item := instance_from_id(ui_replaced.item_id) as Item
		var source_item := instance_from_id(ui_from.item_id) as Item
		
		# 1. Weapon and Ammo loading
		var weapon: RangedWeapon = null
		var ammo: NumberItem = null
		if target_item is RangedWeapon and source_item is NumberItem:
			weapon = target_item
			ammo = source_item
		elif source_item is RangedWeapon and target_item is NumberItem:
			weapon = source_item
			ammo = target_item
			
		if weapon and ammo:
			var res: RangedWeaponResource = weapon.get_resource()
			if res and res.ammo_type.has(ammo.get_item_id()) and weapon.get_round_count() < res.mag_size:
				ItemActionTable.weapon_reload.call(weapon, ammo)
				return
				
		# 2. Ammo / stackable item merging
		if target_item is NumberItem and source_item is NumberItem and target_item.get_item_id() == source_item.get_item_id():
			var stack_limit: int = target_item.get_resource().stack_limit
			var can_take: int = mini(source_item.number, stack_limit - target_item.number)
			if can_take > 0:
				target_item.number += can_take
				source_item.number -= can_take
				if source_item.number <= 0:
					if "owning_gear_equipment_type" in ui_from:
						var p = get_tree().get_first_node_in_group("player")
						if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
							var g = p.inventory.equipment_slots[ui_from.owning_gear_equipment_type]
							if g is Gear:
								var idx = ui_from.get_index()
								if idx >= 0 and idx < g.slots.size() and g.slots[idx] == source_item:
									g.slots[idx] = null
					source_item.queue_free()
				ui_replaced.update_general_ui(target_item)
				if is_instance_valid(player_ref) and is_instance_valid(player_ref.inventory):
					player_ref.inventory.update_inventory_ui()
				return

		# 3. Crafting recipes
		var options := ItemActionTable.create_crafting_options(ui_replaced.item_id, ui_from.item_id)
		if not options.is_empty():
			toggle_item_menu(ui_replaced.get_instance_id(), ui_replaced.global_position, 'Craft', options)
	else:
		var ui_type := ui_from.owning_gear_equipment_type if ui_from.equipment_type == EQUIPMENT_TYPE.SIMPLE_ITEM \
		else ui_from.equipment_type as EQUIPMENT_TYPE
		var slot_index := ui_from.get_index() if not (ui_from is ItemCardUI or ui_from is PickPileItemUI) else -1 as int
		item_index_changed.emit(ui_replaced.owning_gear_equipment_type, ui_replaced.get_index(), ui_type, slot_index)

func is_slot_item_ui(ui: Variant) -> bool:
	return ui is ItemUI and ui.equipment_type == EQUIPMENT_TYPE.SIMPLE_ITEM

func toggle_item_menu(ui_id: int, g_position: Vector2, title: StringName, options: Array[ItemActionTable.ItemAction]) -> void:
	if not item_menu.visible or item_menu.get_meta('ui_id', -1) != ui_id:
		item_menu.set_active(ui_id, g_position, title, options)
		item_menu.visible = true
	else:
		item_menu.visible = false

func show_spin_box(item: NumberItem) -> void:
	%SplitItemDialog.show_dialog(item)

func toggle_inventory() -> void:
	visible = not visible
	if visible:
		item_menu.visible = false
		%SplitItemDialog.visible = false
		if has_node("%CraftingDialog"):
			%CraftingDialog.visible = false
		if is_instance_valid(player_ref) and is_instance_valid(player_ref.inventory):
			player_ref.inventory.update_inventory_ui()
		refresh_pick_pile()
		EventBus.inventory_opened.emit()
		_grab_initial_focus()
	else:
		if has_node("%CraftingDialog"):
			%CraftingDialog.visible = false
		EventBus.inventory_closed.emit()

func _input(event):
	if event.is_action_pressed('inventory'):
		toggle_inventory()
		get_viewport().set_input_as_handled()
	elif visible and (event.is_action_pressed('ui_cancel') or event.is_action_pressed('pause_menu')):
		if has_node("%CraftingDialog") and %CraftingDialog.visible:
			%CraftingDialog.hide_dialog()
		elif item_menu.visible:
			item_menu.visible = false
		else:
			toggle_inventory()
		get_viewport().set_input_as_handled()

func _gui_input(event):
	if item_menu.visible and event.is_pressed():
		item_menu.visible = false

func _grab_initial_focus() -> void:
	for item_ui in get_tree().get_nodes_in_group('item_ui_group'):
		if is_instance_valid(item_ui) and item_ui is Control and item_ui.is_visible_in_tree() and item_ui.get("has_data") == true:
			item_ui.focus_mode = Control.FOCUS_ALL
			item_ui.grab_focus()
			return
	if has_node("%CraftButton"):
		%CraftButton.grab_focus()
