extends Node2D

func _ready() -> void:
	print("=== RUNNING WAVE 20 ADVANCED SURVIVAL & PZ MECHANICS TESTS ===")
	
	# Test 1: Bleeding Blood Scent & Noise Emission
	print("\n[TEST 1] Testing Bleeding Blood Scent mechanics...")
	var player_scene = load("res://character/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)
	player.status.reset()
	player.status.is_bleeding = true
	assert(player.status.is_bleeding == true, "Player bleeding state set")
	
	var result := {"received": false, "type": ""}
	var noise_listener = func(pos: Vector2, radius: float, ntype: String):
		if ntype == "blood_scent":
			result.received = true
			result.type = ntype
	EventBus.noise_emitted.connect(noise_listener)
	
	player.direction = Vector2.RIGHT
	player.velocity = Vector2(50, 0)
	player._bleed_timer = 0.01
	player._physics_process(0.02)
	
	assert(result.received == true, "EventBus emitted blood_scent when player bleeding and moving")
	assert(result.type == "blood_scent", "Received noise type is blood_scent")
	print("  [PASS] Blood scent attracts nearby infected (Project Zomboid sensory mechanic)!")
	EventBus.noise_emitted.disconnect(noise_listener)
	
	# Test 2: Military Checkpoints & Road Obstacle Logic
	print("\n[TEST 2] Testing CheckpointSite scene instancing & structure...")
	var cp_scene = load("res://scenes/environment/checkpoint_site.tscn")
	assert(cp_scene != null, "Checkpoint site scene loaded successfully")
	var cp = cp_scene.instantiate()
	add_child(cp)
	assert(cp.is_in_group("checkpoints"), "Checkpoint added to checkpoints group")
	assert(cp.has_node("TruckWreck"), "Checkpoint has truck wreck entity")
	print("  [PASS] CheckpointSite verified with barricades and military obstacles.")
	
	# Test 3: Crafting Campfire Kit from Sticks (PZ survival loop)
	print("\n[TEST 3] Testing 5x Sticks -> Campfire Kit Crafting Recipe...")
	var recipe_found := false
	for r in ItemActionTable.crafting_recipes:
		if r.result_id == 16 and r.components.size() == 1 and r.components[0].item_id == 14 and r.components[0].quantitiy == 5:
			recipe_found = true
			break
	assert(recipe_found == true, "Crafting recipe 5x Sticks -> Campfire Kit exists")
	print("  [PASS] Emergency campfire crafting from foraged sticks verified.")
	
	# Test 4: Project Zomboid 3x Sticks + Rope -> Wood Piles (Barricade Kit)
	print("\n[TEST 4] Testing 3x Sticks + Rope -> Wood Piles Recipe...")
	var barr_recipe_found := false
	for r in ItemActionTable.crafting_recipes:
		if r.result_id == 15 and r.components.size() == 2:
			var has_sticks := false
			var has_rope := false
			for c in r.components:
				if c.item_id == 14 and c.quantitiy == 3: has_sticks = true
				if c.item_id == 17 and c.quantitiy == 1: has_rope = true
			if has_sticks and has_rope:
				barr_recipe_found = true
				break
	assert(barr_recipe_found == true, "Crafting recipe 3x Sticks + Rope -> Wood Piles exists")
	print("  [PASS] Barricade fortification kit crafting verified.")

	# Test 5: Project Zomboid Stealth Sight & Detection Modifiers in BaseAI
	print("\n[TEST 5] Testing BaseAI Sneak / Aim detection dampening...")
	var ai = BaseAI.new()
	add_child(ai)
	ai.vision_range = 200.0
	ai.vision_angle_deg = 90.0
	ai.facing_direction = Vector2.RIGHT
	
	player.global_position = ai.global_position + Vector2(150.0, 0.0) # 150px away, in front
	player.is_aiming = false
	player.is_sprinting = false
	ai._scan_perception()
	assert(ai.current_target == player, "Zombie perceives normal walking player at 150px")
	
	# Reset AI target and test sneaking
	ai.current_target = null
	ai.current_state = BaseAI.AIState.IDLE
	player.is_aiming = true # PZ sneak: vision range 200 * 0.6 = 120px < 150px
	ai._scan_perception()
	assert(ai.current_target == null, "Zombie cannot spot aiming/sneaking player at 150px (effective vision 120px)!")
	print("  [PASS] Project Zomboid stealth sneak mechanics successfully tested.")
	
	print("\n==========================================")
	print(">>> ALL WAVE 20 CHECKS PASSED CODE 0! <<<")
	print("==========================================")
	get_tree().quit(0)