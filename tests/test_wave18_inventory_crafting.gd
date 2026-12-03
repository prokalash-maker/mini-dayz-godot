extends Node2D

func _ready() -> void:
	print("==================================================")
	print("--- BEGIN WAVE 18: INVENTORY FIXES & CRAFTING ---")
	print("==================================================")
	
	test_player_slot_no_phantom()
	test_item_texture_rendering()
	test_tearing_clothes_into_rags()
	test_crafting_recipes()
	test_pick_pile_click_pickup()
	test_crafting_dialog_and_recipe_status()
	
	print("\n==================================================")
	print(">>> ALL WAVE 18 TESTS PASSED SUCCESSFULLY! (Code 0) <<<")
	print("==================================================")
	get_tree().quit(0)

func test_player_slot_no_phantom() -> void:
	print("\n[TEST 1] Testing PlayerSlot Capacity & No Disappearing Phantom Slot...")
	var player_slot := Gear.create_player_slot()
	assert(player_slot.get_resource().slot_number == 1, "PlayerSlot must have slot_number == 1")
	assert(player_slot.slots.size() == 1, "PlayerSlot slots array must have size 1")
	assert(player_slot.has_empty_slot() == true, "PlayerSlot starts with 1 empty slot")
	
	var apple := ItemCreator.create_item_from_id(58) # Apple
	var added1 := player_slot.add_to_slot(apple)
	assert(added1 == true, "First item must fit into player_slot slot 0")
	assert(player_slot.has_empty_slot() == false, "PlayerSlot is now full (1/1)")
	
	var bandage := ItemCreator.create_item_from_id(23) # Bandage
	var added2 := player_slot.add_to_slot(bandage)
	assert(added2 == false, "Second item must NOT fit into player_slot (no phantom slot 1)")
	print("  [PASS] PlayerSlot size verified: exactly 1 slot, zero phantom invisible slots.")

func test_item_texture_rendering() -> void:
	print("\n[TEST 2] Testing Inventory Item UI Texture Atlas & Boundaries...")
	var item_ui := ItemUI.new()
	var icon_rect := TextureRect.new()
	icon_rect.name = "Icon"
	item_ui.add_child(icon_rect)
	var info := Control.new()
	info.name = "Info"
	var num_lbl := Label.new()
	num_lbl.name = "NumberOrDurability"
	info.add_child(num_lbl)
	item_ui.add_child(info)
	add_child(item_ui)
	
	# Test 1: Standard number item (5.45 ammo ID 0)
	var ammo := ItemCreator.create_item_from_id(0) as NumberItem
	item_ui.update_item_ui(ammo)
	assert(icon_rect.texture is AtlasTexture, "Icon must have AtlasTexture")
	var atlas := icon_rect.texture as AtlasTexture
	assert(atlas.region.position.y < 640.0, "Ammo icon within gui_slot_item boundaries")
	
	# Test 2: High ID / Keycard (ID 202)
	var keycard := ItemCreator.create_item_from_id(202)
	assert(keycard != null, "Keycard must exist")
	item_ui.update_item_ui(keycard)
	var kc_atlas := icon_rect.texture as AtlasTexture
	assert(kc_atlas.atlas == keycard.resource.texture, "Keycard must use its dedicated texture")
	assert(kc_atlas.region.size.x > 0 and kc_atlas.region.size.y > 0, "Keycard region must be valid non-zero")
	print("  [PASS] Keycard ID 202 successfully renders using standalone texture.")

	# Test 3: Melee Weapon (Fire Axe ID 154)
	var axe := ItemCreator.create_item_from_id(154) as MeleeWeapon
	assert(axe != null, "Fire axe must exist")
	item_ui.update_item_ui(axe)
	var axe_atlas := icon_rect.texture as AtlasTexture
	assert(axe_atlas.atlas == item_ui.MELEE_WEAPON_TEXTURE, "Melee weapon must use MELEE_WEAPON_TEXTURE")
	print("  [PASS] Melee weapons render with MELEE_WEAPON_TEXTURE.")

	item_ui.queue_free()

func test_tearing_clothes_into_rags() -> void:
	print("\n[TEST 3] Testing Tearing Clothes/Pants/Bandana into Rags...")
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.add_to_group("player")
	var inv := PlayerInventory.new()
	inv.name = "Inventory"
	player.set("inventory", inv)
	add_child(player)
	player.add_child(inv)
	ItemActionTable.setup(inv, Callable())
	
	# 1. Test tearing T-Shirt (ID 111) -> 2 Rags (ID 22)
	var tshirt := ItemCreator.create_item_from_id(111) # tshirt
	assert(ItemActionTable.can_tear_into_rags(tshirt) == true, "T-shirt must be tearable")
	assert(ItemActionTable.get_rag_count_for_item(tshirt) == 2, "T-shirt must yield 2 rags")
	
	inv.equipment_slots[PlayerInventory.EquipmentType.CLOTHES] = tshirt
	ItemActionTable.tear_into_rags(tshirt)
	
	assert(inv.equipment_slots[PlayerInventory.EquipmentType.CLOTHES] == null, "Clothes slot cleared after tearing")
	var rag: Item = inv.find_item(22)
	assert(rag != null and rag is NumberItem, "Rags must be present in inventory")
	assert((rag as NumberItem).number == 2, "Rags count must be 2")
	print("  [PASS] T-shirt torn into 2 rags and slot properly vacated.")
	
	# 2. Test tearing Bandana (ID 121, Helmet fabric) -> 1 Rag (ID 22)
	var bandana := ItemCreator.create_item_from_id(121)
	assert(ItemActionTable.can_tear_into_rags(bandana) == true, "Bandana must be tearable")
	assert(ItemActionTable.get_rag_count_for_item(bandana) == 1, "Bandana must yield 1 rag")
	
	ItemActionTable.tear_into_rags(bandana)
	assert((rag as NumberItem).number == 3, "Rags stacked to 3 (2 from tshirt + 1 from bandana)")
	print("  [PASS] Bandana fabric headgear torn into 1 rag and stacked cleanly.")
	
	# 3. Test non-fabric helmet cannot be torn (Crusader Helmet 125, Gasmask 126)
	var metal_helmet := ItemCreator.create_item_from_id(125)
	assert(ItemActionTable.can_tear_into_rags(metal_helmet) == false, "Crusader helmet cannot be torn into rags")
	print("  [PASS] Hard metal helmets correctly protected from tearing.")
	
	player.remove_from_group("player")
	player.free()

func test_crafting_recipes() -> void:
	print("\n[TEST 4] Testing Crafting Recipes Execution & Multi-Stack Consumption...")
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.add_to_group("player")
	var inv := PlayerInventory.new()
	inv.name = "Inventory"
	player.set("inventory", inv)
	add_child(player)
	player.add_child(inv)
	ItemActionTable.setup(inv, Callable())
	
	# Equip a large backpack for ample crafting slots
	var bag := ItemCreator.create_item_from_id(147) as Gear # Mountain Backpack (7 slots)
	inv.equipment_slots[PlayerInventory.EquipmentType.BACKPACK] = bag
	
	# Recipe 1: 5 Rags (22) -> 1 Bandage (23) across split stacks (3 rags + 2 rags)
	var rag_stack1 := ItemCreator.create_item_from_id(22) as NumberItem
	rag_stack1.number = 3
	bag.slots[0] = rag_stack1
	
	var rag_stack2 := ItemCreator.create_item_from_id(22) as NumberItem
	rag_stack2.number = 2
	bag.slots[1] = rag_stack2
	
	assert(ItemActionTable.get_total_item_count(22) == 5, "Total rags across stacks must be 5")
	
	# Find 5-rag recipe
	var bandage_recipe: ItemActionTable.CraftingRecipe = null
	for r in ItemActionTable.crafting_recipes:
		if r.result_id == 23 and r.components.size() == 1 and r.components[0].item_id == 22:
			bandage_recipe = r
			break
	assert(bandage_recipe != null, "Bandage recipe from 5 rags must exist")
	
	var status := ItemActionTable.get_recipe_status(bandage_recipe)
	assert(status.can_craft == true, "Bandage recipe must be craftable with 5 rags")
	
	ItemActionTable.execute_craft_recipe(bandage_recipe)
	assert(ItemActionTable.get_total_item_count(22) == 0, "All 5 rags consumed")
	assert(inv.has_item(23) == true, "Crafted Bandage must now exist in inventory")
	print("  [PASS] 5 Rags successfully crafted into 1 Bandage across split stacks.")
	
	# Recipe 2: Rope (17) + Burlap Sack (19) -> Bag (143)
	var rope := ItemCreator.create_item_from_id(17) as NumberItem
	var burlap := ItemCreator.create_item_from_id(19) as NumberItem
	bag.slots[2] = rope
	bag.slots[3] = burlap
	
	var rope_bag_recipe: ItemActionTable.CraftingRecipe = null
	for r in ItemActionTable.crafting_recipes:
		if r.result_id == 143 and r.components.size() == 2:
			rope_bag_recipe = r
			break
	assert(rope_bag_recipe != null, "Bag recipe from rope and burlap must exist")
	assert(ItemActionTable.get_recipe_status(rope_bag_recipe).can_craft == true, "Bag craftable")
	
	ItemActionTable.execute_craft_recipe(rope_bag_recipe)
	assert(inv.has_item(143) == true, "Bag (143) crafted successfully into inventory")
	print("  [PASS] Rope + Burlap Sack crafted into Bag (143).")

	# Recipe 3: Wood Sticks (14) + Bandage (23) -> Splint (26)
	var stick := ItemCreator.create_item_from_id(14) as NumberItem
	inv.put_to_inventory(stick, false)
	assert(inv.has_item(23) == true, "Bandage must still be in inventory")
	assert(inv.has_item(14) == true, "Stick must be in inventory")
	var splint_recipe: ItemActionTable.CraftingRecipe = null
	for r in ItemActionTable.crafting_recipes:
		if r.result_id == 26 and r.components.size() == 2:
			splint_recipe = r
			break
	assert(splint_recipe != null, "Splint recipe must exist")
	assert(ItemActionTable.get_recipe_status(splint_recipe).can_craft == true, "Splint craftable")
	ItemActionTable.execute_craft_recipe(splint_recipe)
	assert(inv.has_item(26) == true, "Splint item (26) created successfully")
	print("  [PASS] Wood Stick + Bandage crafted into Splint.")

	player.remove_from_group("player")
	player.free()

func test_pick_pile_click_pickup() -> void:
	print("\n[TEST 5] Testing Ground Item PickPile Clicking Interaction...")
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.add_to_group("player")
	var inv := PlayerInventory.new()
	inv.name = "Inventory"
	player.set("inventory", inv)
	add_child(player)
	player.add_child(inv)
	
	var ground_item := ItemCreator.create_item_from_id(58) # Apple
	add_child(ground_item)
	
	var pick_ui := PickPileItemUI.new()
	var name_lbl := Label.new()
	name_lbl.name = "Name"
	pick_ui.add_child(name_lbl)
	var icon_rect := TextureRect.new()
	icon_rect.name = "Icon"
	pick_ui.add_child(icon_rect)
	var info := Control.new()
	info.name = "Info"
	var num_lbl := Label.new()
	num_lbl.name = "NumberOrDurability"
	info.add_child(num_lbl)
	pick_ui.add_child(info)
	add_child(pick_ui)
	
	pick_ui.update_item_ui(ground_item)
	assert(pick_ui.item_id == ground_item.get_instance_id(), "PickPile UI tracks ground item")
	
	# Simulate picking up
	pick_ui._pick_up_item(ground_item, inv)
	assert(inv.has_item(58) == true, "Item picked up from PickPile into player inventory")
	print("  [PASS] PickPile single-click pickup successfully placed ground item into inventory.")
	
	pick_ui.queue_free()
	player.queue_free()

func test_crafting_dialog_and_recipe_status() -> void:
	print("\n[TEST 6] Testing Crafting Dialog Initialization & UI Querying...")
	var dialog_scene: PackedScene = load("res://gui/dialog/crafting_dialog.tscn")
	assert(dialog_scene != null, "CraftingDialog scene must load cleanly")
	var dialog = dialog_scene.instantiate()
	add_child(dialog)
	
	dialog.show_dialog()
	assert(dialog.visible == true, "CraftingDialog shown")
	assert(dialog.recipes_container.get_child_count() > 0, "Recipes populated in dialog")
	
	dialog.hide_dialog()
	assert(dialog.visible == false, "CraftingDialog hidden")
	print("  [PASS] CraftingDialog instantiated, populated %d recipes, and toggled cleanly." % dialog.recipes_container.get_child_count())
	dialog.queue_free()
