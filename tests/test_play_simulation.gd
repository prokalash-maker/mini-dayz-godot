extends Node2D

## Simulated Gameplay Bot - Automated Playtest Session
## Simulates a real player playing the game: movement, looting, eating/drinking,
## combat, door interaction, equipment, inventory, and day/night cycle.

var world: GameWorld = null
var player: Player = null
var hud: Control = null
var inv: PlayerInventory = null

func _ready() -> void:
	print("==================================================")
	print("STARTING FULL GAMEPLAY SIMULATION & AUDIT BOT")
	print("==================================================")
	
	# Load GameWorld scene
	var world_scene = load("res://scenes/world/game_world.tscn")
	world = world_scene.instantiate() as GameWorld
	add_child(world)
	
	player = world.player
	hud = world.hud
	inv = player.inventory
	
	await get_tree().process_frame
	await get_tree().process_frame
	
	print("\n>>> STEP 1: Verify Initial Spawn & Status <<<")
	print("Player position: ", player.global_position)
	assert(player.global_position != Vector2.ZERO, "Player must have valid spawn position!")
	assert(player.visible, "Player must be visible!")
	assert(PlayerStatus.health == 100.0, "Player starting health (blood) must be 100!")
	assert(PlayerStatus.hunger > 0.0, "Player starting hunger (food) must be > 0!")
	assert(PlayerStatus.thirst > 0.0, "Player starting thirst (water) must be > 0!")
	
	print("\n>>> STEP 2: Player Movement & Sprint <<<")
	# Simulate moving East for 20 frames
	Input.action_press("move_right")
	var start_pos := player.global_position
	for frame in range(20):
		await get_tree().physics_frame
	Input.action_release("move_right")
	print("Moved East from ", start_pos.x, " to ", player.global_position.x)
	assert(player.global_position.x > start_pos.x, "Player must have moved East!")
	
	# Simulate Sprinting with Shift
	Input.action_press("move_right")
	Input.action_press("sprint")
	var pre_sprint_pos := player.global_position
	for frame in range(20):
		await get_tree().physics_frame
	Input.action_release("sprint")
	Input.action_release("move_right")
	print("Sprinted East to ", player.global_position.x)
	assert(player.global_position.x > pre_sprint_pos.x, "Player must have sprinted East!")
	
	print("\n>>> STEP 3: Nearby Starter Items & Deliberate Pickup [E] <<<")
	# Check spawned starter items around player
	var items_container = world.items_container
	assert(is_instance_valid(items_container), "Items container must exist!")
	var nearby_items = items_container.get_children()
	print("Total items spawned in world: ", nearby_items.size())
	assert(nearby_items.size() > 0, "Items must be spawned!")
	
	# Move player close to the bandage spawned at start
	var bandage_item: Item = null
	for it in nearby_items:
		if is_instance_valid(it) and it is Item and it.get_item_id() == 23:
			bandage_item = it
			break
			
	if bandage_item:
		player.global_position = bandage_item.global_position
		await get_tree().physics_frame
		await get_tree().physics_frame
		
		var area = player.detection_area
		var interactables = area.get_interactable_list()
		print("Interactables detected nearby: ", interactables.size())
		assert(interactables.size() > 0, "Interaction area should detect nearby item!")
		
		# Deliberately press E to pick up
		var ev_e = InputEventAction.new()
		ev_e.action = "interact"
		ev_e.pressed = true
		area._unhandled_input(ev_e)
		await get_tree().physics_frame
		print("Deliberate pickup [E] simulated.")
	
	print("\n>>> STEP 4: Food & Water Consumption <<<")
	# Reduce hunger and thirst slightly to test replenish
	PlayerStatus.hunger = 70.0
	PlayerStatus.thirst = 70.0
	
	# Create Apple (58) and Water (82) and consume them
	var apple = ItemCreator.create_item_from_id(58)
	var water = ItemCreator.create_item_from_id(82)
	add_child(apple)
	add_child(water)
	
	# Use apple
	SurvivalSystem.instance.use_item(apple)
	print("Consumed Apple: hunger changed to ", PlayerStatus.hunger)
	assert(PlayerStatus.hunger > 70.0, "Hunger should increase (replenish) after eating apple!")
	
	# Use water
	SurvivalSystem.instance.use_item(water)
	print("Consumed Water: thirst changed to ", PlayerStatus.thirst)
	assert(PlayerStatus.thirst > 70.0, "Thirst should increase (replenish) after drinking!")
	
	print("\n>>> STEP 5: Equipping Clothes & Backpack Capacity <<<")
	var jacket = ItemCreator.create_item_from_id(104) # Paramedic Jacket (slots: 3)
	var backpack = ItemCreator.create_item_from_id(143) # Bag (slots: 3)
	add_child(jacket)
	add_child(backpack)
	
	inv.put_to_inventory(jacket, true)
	inv.put_to_inventory(backpack, true)
	
	assert(is_instance_valid(inv.equipment_slots[PlayerInventory.EquipmentType.CLOTHES]), "Jacket must be equipped in CLOTHES slot!")
	assert(is_instance_valid(inv.equipment_slots[PlayerInventory.EquipmentType.BACKPACK]), "Backpack must be equipped in BACKPACK slot!")
	
	# Verify player visibility and sprite integrity
	assert(player.visible, "Player must remain visible after equipping clothes!")
	var sprites = player.get_node("Sprites")
	assert(sprites.get_child(0).texture != null, "Skin sprite must NOT be cleared!")
	print("Clothes and backpack equipped successfully. Player visible: ", player.visible)
	
	print("\n>>> STEP 6: Combat Simulation (Zombie vs Player) <<<")
	var zombie_scene = load("res://scenes/ai/zombie.tscn")
	var zombie = zombie_scene.instantiate()
	world.entities_container.add_child(zombie)
	zombie.global_position = player.global_position + Vector2(60, 0)
	
	# Check zombie sprite dimensions
	var zs: Sprite2D = zombie.sprite
	assert(is_equal_approx(float(zs.texture.get_width()) / zs.hframes, 32.0), "Zombie sprite frame width must be 32!")
	assert(is_equal_approx(float(zs.texture.get_height()) / zs.vframes, 32.0), "Zombie sprite frame height must be 32!")
	
	# Simulate zombie detection and attack
	print("Zombie spawned at: ", zombie.global_position, " Distance to player: ", player.global_position.distance_to(zombie.global_position))
	zombie.current_target = player
	zombie.current_state = BaseAI.AIState.CHASE
	for frame in range(15):
		zombie._physics_process(0.016)
		await get_tree().physics_frame
	
	# Hit zombie with weapon/melee
	var initial_zhp = zombie.health
	zombie.take_damage(25.0, player)
	print("Zombie damaged: HP went from ", initial_zhp, " to ", zombie.health)
	assert(zombie.health < initial_zhp, "Zombie must take damage from player attack!")
	
	# Kill zombie
	zombie.take_damage(100.0, player)
	assert(zombie.health <= 0 or zombie.current_state == BaseAI.AIState.DEAD, "Zombie must die when lethal damage dealt!")
	print("Zombie killed successfully.")
	
	print("\n>>> STEP 7: Door Interaction & Shelter <<<")
	var doors = world.find_children("", "Door", true, false)
	print("Total doors found in world: ", doors.size())
	assert(doors.size() > 0, "Buildings in world should contain doors!")
	var door = doors[0] as Door
	assert("is_opened" in door, "Door must have is_opened property")
	var inter_area = door.get_node("InteractionArea")
	inter_area.interact()
	assert(door.is_opened == true, "Door interact() must open door!")
	inter_area.interact()
	assert(door.is_opened == false, "Door interact() second time must close door!")
	print("Door mechanics verified successfully on door at: ", door.global_position)
	
	print("\n>>> STEP 8: Minimap Fog of War & Player Position <<<")
	var minimap: MinimapUI = world.get_node("CanvasLayer/MinimapUI")
	minimap.show_map()
	assert(minimap.visible, "Minimap must be visible when shown!")
	var px := int(player.global_position.x / 1020.0)
	var py := int(player.global_position.y / 1020.0)
	if px >= 0 and px < 16 and py >= 0 and py < 16:
		assert(minimap.discovered_blocks[px][py] == true, "Player chunk must be discovered on minimap!")
	minimap.hide_map()
	assert(not minimap.visible, "Minimap must hide cleanly!")
	print("Minimap revealed exploration around player correctly.")
	
	print("\n>>> STEP 9: Save & Load Cycle <<<")
	var save_ok = SaveManager.save_game("test_play_save")
	print("Game saved successfully: ", save_ok)
	assert(save_ok, "SaveManager must save state without errors!")
	
	var load_data = SaveManager.load_game("test_play_save")
	assert(load_data != null and not load_data.is_empty(), "SaveManager must load saved data!")
	print("Loaded save data with keys: ", load_data.keys())
	var components: Dictionary = load_data.get("components", {})
	assert(components.has("player"), "Save components must contain player data!")
	assert(components.has("world"), "Save components must contain world data!")
	print("Player saved data: ", components["player"].keys())
	
	print("\n==================================================")
	print(">>> ALL GAMEPLAY SIMULATION TESTS PASSED (Code 0) <<<")
	print("==================================================")
	world.queue_free()
	get_tree().quit(0)
