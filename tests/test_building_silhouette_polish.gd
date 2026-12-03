extends Node2D

func _ready() -> void:
	print("\n==================================================")
	print("STARTING TEST: BUILDING OCCLUSION & SILHOUETTE POLISH")
	print("==================================================")
	
	var player_sc := preload("res://character/player/player.tscn")
	var player = player_sc.instantiate() as CharacterBody2D
	add_child(player)
	player.global_position = Vector2(0, 0)
	
	await get_tree().process_frame
	await get_tree().process_frame
	
	# TEST 1: Silhouette positioning exactly on player
	print("\n--- TEST 1: Exact Silhouette Positioning ---")
	var sprites: Node2D = player.get_node("Sprites")
	var skin: Sprite2D = player.get_node("Sprites/Skin")
	var silhouette: Sprite2D = player.silhouette
	
	assert(silhouette != null, "Silhouette exists")
	assert(silhouette.position == sprites.position, "Silhouette position matches Sprites position (0, -14)")
	assert(silhouette.offset == skin.offset, "Silhouette offset matches Skin offset")
	assert(silhouette.z_index == 2, "Silhouette z_index is 2 (above roof)")
	assert(silhouette.z_as_relative == false, "Silhouette z_as_relative is false")
	print("  [PASS] Silhouette position: ", silhouette.position, " exactly matches Sprites: ", sprites.position)
	print("  [PASS] Silhouette z_index is 2 and non-relative!")
	
	# TEST 2: Building occlusion bounds & left/right margin safety
	print("\n--- TEST 2: Roof Occlusion Left / Right / Behind Safety ---")
	var house_sc := preload("res://environment/building/city_house_3.tscn") # Has wide 84px margin in raw texture
	var house = house_sc.instantiate() as Building
	add_child(house)
	house.global_position = Vector2(500, 500)
	
	var roof_rect: Rect2 = house._roof_rect
	print("  City house 3 roof rect: ", roof_rect)
	# Left wall is at -151, inset is 6 -> rect.position.x = -145
	# Right wall is at +151, inset is 6 -> rect.end.x = +145
	assert(roof_rect.position.x >= -146.0 and roof_rect.position.x <= -144.0, "Left occlusion edge matches inset wall")
	assert(roof_rect.end.x >= 144.0 and roof_rect.end.x <= 146.0, "Right occlusion edge ignores 84px empty padding!")
	
	# Simulate player walking to the LEFT of the building
	player.global_position = house.global_position + Vector2(-160, -100) # Left of house
	var local_p_left = house.to_local(player.global_position)
	assert(not roof_rect.has_point(local_p_left), "Left of building is NOT inside roof rect")
	print("  [PASS] Walking to the LEFT of building does not trigger occlusion!")
	
	# Simulate player walking to the RIGHT of the building (where the 84px texture padding used to be)
	player.global_position = house.global_position + Vector2(160, -100) # Right of house
	var local_p_right = house.to_local(player.global_position)
	assert(not roof_rect.has_point(local_p_right), "Right of building is NOT inside roof rect")
	print("  [PASS] Walking to the RIGHT of building does not trigger occlusion!")
	
	# Simulate player walking in FRONT of the building
	player.global_position = house.global_position + Vector2(0, 50) # South / In front
	var local_p_front = house.to_local(player.global_position)
	assert(not roof_rect.has_point(local_p_front), "In front of building is NOT inside roof rect")
	print("  [PASS] Walking in FRONT of building does not trigger occlusion!")
	
	# Simulate player walking BEHIND the building
	player.global_position = house.global_position + Vector2(0, -150) # North / Behind roof
	var local_p_behind = house.to_local(player.global_position)
	assert(roof_rect.has_point(local_p_behind), "Behind building IS inside roof rect")
	house._on_behind_entered(player)
	assert(player.silhouette.visible == true, "Silhouette active when behind building")
	print("  [PASS] Walking BEHIND building activates crisp silhouette!")
	
	# TEST 3: Multiple buildings & No stuck state
	print("\n--- TEST 3: Multi-building Traversal & Anti-Stuck Dictionary ---")
	var house2_sc := preload("res://environment/building/city_house_1.tscn")
	var house2 = house2_sc.instantiate() as Building
	add_child(house2)
	house2.global_position = Vector2(800, 500)
	
	# Enter house 2 as well
	house2._on_behind_entered(player)
	assert(player.silhouette.visible == true, "Still behind building")
	
	# Exit house 1
	house._on_behind_exited(player)
	assert(player.silhouette.visible == true, "Still behind house 2")
	
	# Exit house 2
	house2._on_behind_exited(player)
	assert(player.silhouette.visible == false, "Cleanly disabled when exiting both houses!")
	print("  [PASS] Exiting both buildings toggles silhouette off without stuck counter!")
	
	# Enter house 1 and simulate chunk unload / deletion of building
	house._on_behind_entered(player)
	assert(player.silhouette.visible == true, "Behind house 1")
	house.queue_free()
	
	# Wait one frame for queue_free
	await get_tree().process_frame
	
	# Player visibility update automatically handles freed building
	player._update_silhouette_visibility()
	assert(player.silhouette.visible == false, "Freed building does not keep player silhouette stuck!")
	print("  [PASS] Building deletion/unloading clears player occlusion cleanly!")
	
	print("\n==================================================")
	print("ALL SILHOUETTE & OCCLUSION POLISH TESTS PASSED! CODE 0")
	print("==================================================")
	get_tree().quit(0)
