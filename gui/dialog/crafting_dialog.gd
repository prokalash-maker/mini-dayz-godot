extends Control

class_name CraftingDialog

signal crafting_closed

@onready var recipes_container: VBoxContainer = %RecipesList
@onready var clothes_container: VBoxContainer = %ClothesList
@onready var close_btn: Button = %CloseButton

func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(hide_dialog)

func show_dialog() -> void:
	refresh_recipes()
	visible = true
	_grab_initial_focus()

func _grab_initial_focus() -> void:
	for row in recipes_container.get_children():
		for ch in row.get_children():
			for sub in ch.get_children():
				if sub is Button and not sub.disabled:
					sub.call_deferred("grab_focus")
					return
	if is_instance_valid(close_btn):
		close_btn.call_deferred("grab_focus")

func hide_dialog() -> void:
	visible = false
	crafting_closed.emit()

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide_dialog()
		get_viewport().set_input_as_handled()

func refresh_recipes() -> void:
	# Clear old recipe entries
	for child in recipes_container.get_children():
		child.queue_free()
	for child in clothes_container.get_children():
		child.queue_free()
		
	# 1. Populate Crafting Recipes
	var recipes: Array[ItemActionTable.CraftingRecipe] = ItemActionTable.crafting_recipes
	for recipe in recipes:
		var status: Dictionary = ItemActionTable.get_recipe_status(recipe)
		var row := _create_recipe_row(status)
		recipes_container.add_child(row)
		
	# 2. Populate Clothes that can be torn into rags
	var inv_items := ItemActionTable.get_all_inventory_items()
	var found_tearable := false
	for it in inv_items:
		if is_instance_valid(it) and ItemActionTable.can_tear_into_rags(it):
			found_tearable = true
			var row := _create_tear_row(it)
			clothes_container.add_child(row)
			
	if not found_tearable:
		var empty_lbl := Label.new()
		empty_lbl.text = "No clothes/fabric available to tear / Нет подходящей одежды"
		empty_lbl.modulate = Color(0.7, 0.7, 0.7, 0.8)
		empty_lbl.add_theme_font_size_override("font_size", 10)
		clothes_container.add_child(empty_lbl)

func _create_recipe_row(status: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	var h_box := HBoxContainer.new()
	h_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	panel.add_child(h_box)
	
	# Left: Info (Title and Components)
	var v_box := VBoxContainer.new()
	v_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_box.add_child(v_box)
	
	var title_lbl := Label.new()
	var res_name: String = status.result_name
	var qty: int = status.result_quantity
	title_lbl.text = "%s (x%d)" % [res_name, qty] if qty > 1 else res_name
	title_lbl.add_theme_font_size_override("font_size", 12)
	v_box.add_child(title_lbl)
	
	var comps_str := ""
	for comp in status.components:
		var comp_name: String = ItemCreator.get_item_name_by_id(comp.item_id)
		var comp_txt := "%s: %d/%d" % [comp_name, comp.current, comp.needed]
		if not comp.consumed:
			comp_txt += " (tool)"
		if not comps_str.is_empty():
			comps_str += ", "
		comps_str += comp_txt
		
	var comp_lbl := Label.new()
	comp_lbl.text = comps_str
	comp_lbl.add_theme_font_size_override("font_size", 10)
	if status.can_craft:
		comp_lbl.modulate = Color(0.4, 1.0, 0.4) # Green
	else:
		comp_lbl.modulate = Color(1.0, 0.7, 0.4) # Orange/Red
	v_box.add_child(comp_lbl)
	
	# Right: Craft Button
	var btn := Button.new()
	btn.text = "Craft / Создать"
	btn.disabled = not status.can_craft
	btn.custom_minimum_size = Vector2(90, 24)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 11)
	var rec: ItemActionTable.CraftingRecipe = status.recipe
	btn.pressed.connect(func():
		ItemActionTable.execute_craft_recipe(rec)
		refresh_recipes()
	)
	h_box.add_child(btn)
	
	return panel

func _create_tear_row(item: Item) -> PanelContainer:
	var panel := PanelContainer.new()
	var h_box := HBoxContainer.new()
	h_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	panel.add_child(h_box)
	
	var v_box := VBoxContainer.new()
	v_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_box.add_child(v_box)
	
	var name_lbl := Label.new()
	var is_eq := false
	var p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
		is_eq = item in p.inventory.equipment_slots
	name_lbl.text = "%s %s" % [item.get_item_name(), "[Equipped / Надето]" if is_eq else ""]
	name_lbl.add_theme_font_size_override("font_size", 11)
	v_box.add_child(name_lbl)
	
	var rag_count: int = ItemActionTable.get_rag_count_for_item(item)
	var desc_lbl := Label.new()
	desc_lbl.text = "Yields %d Rags / Дает %d шт тряпок" % [rag_count, rag_count]
	desc_lbl.add_theme_font_size_override("font_size", 10)
	desc_lbl.modulate = Color(0.6, 0.9, 1.0)
	v_box.add_child(desc_lbl)
	
	var btn := Button.new()
	btn.text = "Tear / Разрезать"
	btn.custom_minimum_size = Vector2(90, 24)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(func():
		ItemActionTable.tear_into_rags(item)
		refresh_recipes()
	)
	h_box.add_child(btn)
	
	return panel
