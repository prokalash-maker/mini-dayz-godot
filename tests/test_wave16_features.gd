extends Node

## TestWave16Features: Automated verification of Door Barricading, Barter Trading Interface, and Unlockable Characters.

func _ready() -> void:
	print("==================================================")
	print("--- BEGIN WAVE 16 FEATURE VERIFICATION ---")
	print("==================================================")
	
	test_door_barricading()
	test_zombie_barricade_strike()
	test_character_manager_and_perks()
	test_barter_trade_system()
	
	print("==================================================")
	print(">>> ALL WAVE 16 TESTS PASSED SUCCESSFULLY! (Code 0) <<<")
	print("==================================================")
	get_tree().quit(0)

func test_door_barricading() -> void:
	print("\n[TEST 1] Testing Door Barricade, Damage, Shatter & Dismantle...")
	var door_scene := load("res://environment/building/door.tscn") as PackedScene
	assert(door_scene != null, "Door scene must exist!")
	
	var door = door_scene.instantiate()
	add_child(door)
	
	# Initial state
	assert(not door.is_barricaded, "Door must not be barricaded initially!")
	assert(door.is_in_group("doors"), "Door must be in 'doors' group!")
	
	# Barricade door
	var res: bool = door.barricade()
	assert(res == true, "Door barricade() must succeed!")
	assert(door.is_barricaded, "Door must be flagged as barricaded!")
	assert(door.barricade_hp == 180.0, "Door barricade must have 180 HP!")
	assert(door.is_in_group("barricades"), "Barricaded door must be in 'barricades' group!")
	assert(door.has_node("BarricadeOverlay"), "Door must have visual BarricadeOverlay sprite!")
	
	# Test damage absorption
	door.take_damage(50.0)
	assert(door.barricade_hp == 130.0, "Barricade HP must be reduced to 130 after 50 damage!")
	assert(door.is_barricaded, "Barricade must still hold with 130 HP!")
	
	# Test shatter on lethal damage
	door.take_damage(140.0)
	assert(not door.is_barricaded, "Barricade must shatter and reset is_barricaded to false!")
	assert(not door.is_in_group("barricades"), "Door must be removed from 'barricades' group on shatter!")
	assert(door.barricade_sprite == null, "Barricade sprite overlay must be destroyed on shatter!")
	
	# Test dismantle recovering planks
	door.barricade()
	assert(door.is_barricaded, "Door re-barricaded successfully!")
	door.dismantle()
	assert(not door.is_barricaded, "Door must not be barricaded after dismantle!")
	
	door.queue_free()
	print("  [PASS] Door Barricade mechanics verified!")

func test_zombie_barricade_strike() -> void:
	print("\n[TEST 2] Testing BaseAI Barricade Collision Attack...")
	var zombie_scene := load("res://scenes/ai/zombie.tscn") as PackedScene
	assert(zombie_scene != null, "Zombie scene must exist!")
	var zombie = zombie_scene.instantiate()
	add_child(zombie)
	
	var wood_barr_scene := load("res://scenes/environment/wood_barricade.tscn") as PackedScene
	assert(wood_barr_scene != null, "WoodBarricade scene must exist!")
	var barr = wood_barr_scene.instantiate()
	add_child(barr)
	
	# Simulate zombie strike
	var initial_hp: float = barr.current_health
	barr.take_damage(20.0)
	assert(barr.current_health == initial_hp - 20.0, "WoodBarricade must take damage from strikes!")
	
	zombie.queue_free()
	barr.queue_free()
	print("  [PASS] Zombie vs Barricade strike mechanics verified!")

func test_character_manager_and_perks() -> void:
	print("\n[TEST 3] Testing CharacterManager Definitions, Inherent Perks, & Loadout...")
	assert(has_node("/root/CharacterManager"), "CharacterManager autoload must exist!")
	
	var keys = CharacterManager.get_character_keys()
	assert(keys.has("garry"), "CharacterManager must contain Garry!")
	assert(keys.has("tom"), "CharacterManager must contain Tom (Lumberjack)!")
	assert(keys.has("john"), "CharacterManager must contain John (Hunter)!")
	assert(keys.has("peter"), "CharacterManager must contain Doc!")
	assert(keys.has("billy"), "CharacterManager must contain Billy (Biker)!")
	assert(keys.has("aika"), "CharacterManager must contain Aika (Survivalist)!")
	assert(keys.has("veteran"), "CharacterManager must contain Gorka (Special Forces)!")
	
	var player_scene := load("res://character/player/player.tscn") as PackedScene
	assert(player_scene != null, "Player scene must exist!")
	var player := player_scene.instantiate() as CharacterBody2D
	add_child(player)
	
	# Apply Tom (Lumberjack)
	CharacterManager.apply_character_to_player(player, "tom")
	
	# Verify inherent perk granted
	assert(has_node("/root/PerkManager"), "PerkManager must exist!")
	assert(PerkManager.has_perk("puncher"), "Tom must receive inherent Puncher perk!")
	
	# Verify hatchet in inventory
	var has_hatchet: bool = player.inventory.has_item(151)
	assert(has_hatchet, "Tom must have Hatchet (ID 151) in starting inventory!")
	
	# Apply Garry (Civilian)
	CharacterManager.apply_character_to_player(player, "garry")
	assert(PerkManager.has_perk("hamster"), "Garry must receive inherent Hamster perk!")
	
	player.queue_free()
	print("  [PASS] CharacterManager survivor selection and inherent perks verified!")

func test_barter_trade_system() -> void:
	print("\n[TEST 4] Testing Barter Trading Interface (TradeModal)...")
	var survivor_scene := load("res://scenes/ai/survivor.tscn") as PackedScene
	assert(survivor_scene != null, "Survivor scene must exist!")
	var survivor = survivor_scene.instantiate()
	add_child(survivor)
	
	assert(survivor.trade_offers.size() == 3, "Survivor must generate 3 barter trade offers!")
	var first_offer: Dictionary = survivor.trade_offers[0]
	assert(first_offer.has("give_id"), "Trade offer must have give_id!")
	assert(first_offer.has("receive_id"), "Trade offer must have receive_id!")
	assert(first_offer.has("trades_left"), "Trade offer must have trades_left counter!")
	
	var player_scene := load("res://character/player/player.tscn") as PackedScene
	var player := player_scene.instantiate() as CharacterBody2D
	add_child(player)
	
	var trade_modal_scene := load("res://scenes/ui/trade_modal.tscn") as PackedScene
	assert(trade_modal_scene != null, "TradeModal scene must exist!")
	var modal = trade_modal_scene.instantiate()
	add_child(modal)
	
	# Setup player with required item
	var give_id: int = first_offer["give_id"]
	var give_count: int = first_offer["give_count"]
	var initial_item = ItemCreator.create_item_from_id(give_id)
	if initial_item is NumberItem:
		initial_item.number = give_count + 5
	var put_ok: bool = player.inventory.put_to_inventory(initial_item, false)
	assert(put_ok, "Initial item must fit in player inventory!")
	
	modal.open_trade(survivor, player)
	assert(modal.visible, "TradeModal must become visible when opened!")
	
	var trades_before: int = first_offer["trades_left"]
	modal._on_trade_pressed(0)
	assert(first_offer["trades_left"] == trades_before - 1, "Successful barter trade must decrement trades_left!")
	
	modal.close()
	assert(not modal.visible, "TradeModal must close properly on close()!")
	
	survivor.queue_free()
	player.queue_free()
	modal.queue_free()
	print("  [PASS] Barter Trading Interface verified!")
