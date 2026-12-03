extends Node2D

## Comprehensive test suite for Crafting, Basebuilding, Perks, and Survivors

const SurvivorAIScript = preload("res://scripts/ai/survivor_ai.gd")

func _ready() -> void:
	print("========================================")
	print("STARTING TEST: CRAFTING, PERKS & BASES")
	print("========================================")
	
	# Create player instance
	var player_scene := preload("res://character/player/player.tscn")
	var player := player_scene.instantiate() as CharacterBody2D
	add_child(player)
	player.global_position = Vector2(100, 100)
	
	await get_tree().process_frame
	await get_tree().process_frame

	# ----------------------------------------------------
	# TEST 1: Tearing clothes into rags
	# ----------------------------------------------------
	print("\n--- TEST 1: Tearing clothes into rags ---")
	var tshirt: Item = ItemCreator.create_item_from_id(111) # tshirt
	player.inventory.put_to_inventory(tshirt, false)
	assert(is_instance_valid(tshirt), "T-shirt created")
	
	var initial_rags: int = _count_item(player, 22)
	ItemActionTable.tear_into_rags(tshirt)
	var final_rags: int = _count_item(player, 22)
	assert(final_rags == initial_rags + 2, "Tearing clothes gave 2 rags!")
	print("  [PASS] Successfully tore clothes into 2 clean rags (rag count: %d -> %d)" % [initial_rags, final_rags])

	# ----------------------------------------------------
	# TEST 2: Crafting Recipes
	# ----------------------------------------------------
	print("\n--- TEST 2: Crafting Recipes ---")
	# 2A: Rope + Burlap sack = Bag
	var rope: Item = ItemCreator.create_item_from_id(17)
	var burlap: Item = ItemCreator.create_item_from_id(19)
	player.inventory.put_to_inventory(rope, false)
	player.inventory.put_to_inventory(burlap, false)
	
	var craft_opts: Array = ItemActionTable.get_inventory_crafting_options(rope)
	var has_bag_craft := false
	for opt in craft_opts:
		if "Bag" in str(opt.name):
			has_bag_craft = true
			opt.action.call()
			break
	assert(has_bag_craft, "Craft Bag option appeared in context menu")
	var has_crafted_bag := false
	for g in player.inventory.equipment_slots:
		if is_instance_valid(g):
			if g.get_item_id() == 143: # equipped as backpack
				has_crafted_bag = true
			elif g is Gear:
				for sub in g.slots:
					if is_instance_valid(sub) and sub.get_item_id() == 143:
						has_crafted_bag = true
	assert(has_crafted_bag, "Bag successfully crafted into inventory!")
	print("  [PASS] Crafted Bag (3 slots) from Rope + Burlap sack!")

	# 2B: Wood sticks + Knife = 5 Crafted Arrows
	var sticks: Item = ItemCreator.create_item_from_id(14) # wood_sticks
	var knife: Item = ItemCreator.create_item_from_id(162) # army_knife
	player.inventory.put_to_inventory(sticks, false)
	player.inventory.put_to_inventory(knife, false)
	
	var arrow_opts: Array = ItemActionTable.get_inventory_crafting_options(sticks)
	var has_arrow_craft := false
	for opt in arrow_opts:
		if "Arrow" in str(opt.name):
			has_arrow_craft = true
			opt.action.call()
			break
	assert(has_arrow_craft, "Craft Arrows option appeared")
	assert(_count_item(player, 11) >= 5, "Crafted 5 arrows!")
	print("  [PASS] Crafted 5 arrows using Knife + Wood sticks!")

	# ----------------------------------------------------
	# TEST 3: Basebuilding (Fireplace & Tent)
	# ----------------------------------------------------
	print("\n--- TEST 3: Basebuilding (Campfire & Meat Cooking & Tent) ---")
	# 3A: Campfire deployment and cooking
	var campfire_kit := ItemCreator.create_item_from_id(16) as NumberItem
	player.inventory.put_to_inventory(campfire_kit, false)
	ItemActionTable.deploy_campfire(campfire_kit)
	
	var fps := get_tree().get_nodes_in_group("fireplaces")
	assert(not fps.is_empty(), "Fireplace spawned in world")
	var fp = fps[0]
	assert(fp.is_lit, "Fireplace is lit and emitting heat")
	
	# Cooking raw meat
	var raw_meat: Item = ItemCreator.create_item_from_id(70) # raw_steak
	player.inventory.put_to_inventory(raw_meat, false)
	var cooked_success = fp.cook_player_meat(player)
	assert(cooked_success, "Cooked raw meat on campfire")
	assert(_count_item(player, 71) > 0, "Cooked steak now in inventory!")
	print("  [PASS] Campfire deployed, lit, and cooked raw steak into savory cooked steak!")

	# 3B: Tent deployment and packing
	var tent_item: Item = ItemCreator.create_item_from_id(144) # civilian_tent
	player.inventory.put_to_inventory(tent_item, false)
	ItemActionTable.deploy_tent(tent_item)
	
	var tents := get_tree().get_nodes_in_group("tents")
	assert(not tents.is_empty(), "Civilian tent spawned in world")
	var tent = tents[0]
	
	# Pack up empty tent
	var packed = tent.pack_up(player)
	assert(packed, "Packed up tent")
	assert(_count_item(player, 144) > 0, "Tent returned to inventory as item!")
	print("  [PASS] Civilian Tent deployed as shelter and safely packed up back into inventory!")

	# ----------------------------------------------------
	# TEST 4: PerkManager
	# ----------------------------------------------------
	print("\n--- TEST 4: Perk Progression System ---")
	PerkManager.reset()
	assert(PerkManager.perk_points == 0, "Perk points start at 0")
	PerkManager.add_score(250)
	assert(PerkManager.score == 250, "Score added")
	assert(PerkManager.perk_points == 2, "Awarded 2 perk points for 250 score")
	
	var spr_unlocked := PerkManager.unlock_perk("sprinter")
	assert(spr_unlocked, "Unlocked sprinter perk")
	assert(PerkManager.has_perk("sprinter"), "Has sprinter perk")
	assert(PerkManager.perk_points == 1, "Spent 1 perk point (remaining: 1)")
	
	var sharp_unlocked := PerkManager.unlock_perk("sharpshooter")
	assert(sharp_unlocked, "Unlocked sharpshooter perk")
	assert(PerkManager.has_perk("sharpshooter"), "Has sharpshooter perk")
	assert(PerkManager.perk_points == 0, "All points spent")
	print("  [PASS] PerkManager score accumulation, point calculation and perk unlocking verified!")

	# ----------------------------------------------------
	# TEST 5: Neutral Survivors & Quests
	# ----------------------------------------------------
	print("\n--- TEST 5: Neutral Survivors & Quests ---")
	var surv_scene := preload("res://scenes/ai/survivor.tscn")
	var survivor = surv_scene.instantiate()
	add_child(survivor)
	survivor.global_position = player.global_position + Vector2(30, 0)
	survivor.quest_type = 0 # NEED_BANDAGE
	
	# Give player a bandage for the quest
	var bnd := ItemCreator.create_item_from_id(23) # bandage
	player.inventory.put_to_inventory(bnd, false)
	
	var init_score: int = PerkManager.score
	var dialog_reply = survivor.interact(player)
	assert("God bless you" in str(dialog_reply) or "+100" in str(dialog_reply), "Quest completed with thank you message")
	assert(survivor.quest_completed, "Survivor quest marked completed")
	assert(PerkManager.score == init_score + 100, "Awarded +100 score for helping survivor")
	print("  [PASS] Survivor interacted peacefully, completed quest and rewarded the player!")

	print("\n========================================")
	print("ALL NEW SYSTEMS VERIFIED! CODE 0")
	print("========================================")
	get_tree().quit(0)

func _count_item(player: CharacterBody2D, item_id: int) -> int:
	var count := 0
	if not is_instance_valid(player) or not "inventory" in player:
		return 0
	for gear in player.inventory.equipment_slots:
		if is_instance_valid(gear):
			if gear.get_item_id() == item_id:
				if gear is NumberItem:
					count += gear.number
				else:
					count += 1
			if gear is Gear:
				for sub in gear.slots:
					if is_instance_valid(sub) and sub.get_item_id() == item_id:
						if sub is NumberItem:
							count += sub.number
						else:
							count += 1
	return count
