extends Node

## Automated test suite for Phase 8: Procedural World & Chunk Streaming
## Validates:
## 1. Seed determinism & reproducibility (grid, towns, roads, water, locations)
## 2. ChunkManager coordinate transformations and boundary checks
## 3. Dynamic chunk loading / unloading via EventBus signals
## 4. Distance-based location culling and activation
## 5. Full GameWorld integration with chunk streaming

const GroundScene := preload("res://environment/ground.tscn")
const GameWorldScene := preload("res://scenes/world/game_world.tscn")

func _ready() -> void:
	print("==================================================")
	print("RUNNING PHASE 8: PROCEDURAL WORLD & CHUNKING TESTS")
	print("==================================================")
	
	var all_passed := true
	all_passed = test_seed_determinism_deep() and all_passed
	all_passed = test_chunk_coordinates() and all_passed
	all_passed = test_chunk_streaming_signals() and all_passed
	all_passed = test_location_culling() and all_passed
	all_passed = test_gameworld_chunking_integration() and all_passed
	
	print("==================================================")
	if all_passed:
		print("PHASE 8 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 8 TESTS FAILED!")
		get_tree().quit(1)

# ------------------------------------------------------------------------------
# TEST 1: Deep Seed Determinism & Reproducibility
# ------------------------------------------------------------------------------
func test_seed_determinism_deep() -> bool:
	print("\n[TEST 1] Testing comprehensive seed determinism and regeneration...")
	var test_seed := 8675309
	
	var g1 = GroundScene.instantiate()
	g1.map_seed = test_seed
	add_child(g1)
	
	var towns1: Array = g1.towns.duplicate()
	var roads_count1: int = g1.roads.size()
	var locations_count1: int = g1.locations.size()
	var grid_copy1: Array = []
	for row in g1.grid:
		grid_copy1.append(row.duplicate())
	g1.queue_free()
	
	var g2 = GroundScene.instantiate()
	g2.map_seed = test_seed
	add_child(g2)
	
	var towns2: Array = g2.towns.duplicate()
	var roads_count2: int = g2.roads.size()
	var locations_count2: int = g2.locations.size()
	var grid_copy2: Array = []
	for row in g2.grid:
		grid_copy2.append(row.duplicate())
		
	# Verification 1: Town counts & coords
	if towns1.size() != towns2.size() or towns1 != towns2:
		printerr("  FAIL: Towns differ across identical seeds: %s vs %s" % [str(towns1), str(towns2)])
		g2.queue_free()
		return false
		
	# Verification 2: Road counts
	if roads_count1 != roads_count2:
		printerr("  FAIL: Road count differs: %d vs %d" % [roads_count1, roads_count2])
		g2.queue_free()
		return false
		
	# Verification 3: Locations count
	if locations_count1 != locations_count2:
		printerr("  FAIL: Locations count differs: %d vs %d" % [locations_count1, locations_count2])
		g2.queue_free()
		return false
		
	# Verification 4: Full grid cell parity
	var grid_mismatch := 0
	var map_limit: int = g2.MAP_SIZE_IN_BLOCKS
	for y in range(map_limit):
		for x in range(map_limit):
			if grid_copy1[y][x] != grid_copy2[y][x]:
				grid_mismatch += 1
	if grid_mismatch > 0:
		printerr("  FAIL: Found %d mismatched blocks in grid!" % grid_mismatch)
		g2.queue_free()
		return false
		
	# Verification 5: Regeneration determinism on same instance
	g2.regenerate()
	if g2.towns != towns1:
		printerr("  FAIL: Towns differed after calling g.regenerate()")
		g2.queue_free()
		return false
		
	g2.queue_free()
	
	# Verification 6: Different seed produces different layout
	var g3 = GroundScene.instantiate()
	g3.map_seed = 99911122
	add_child(g3)
	var towns3: Array = g3.towns.duplicate()
	g3.queue_free()
	
	if towns1 == towns3:
		printerr("  FAIL: Distinct seeds produced identical town layouts!")
		return false
		
	print("  PASS: Seed determinism verified across instances, grid cells, and regeneration.")
	return true

# ------------------------------------------------------------------------------
# TEST 2: ChunkManager Coordinate Math & Bounds
# ------------------------------------------------------------------------------
func test_chunk_coordinates() -> bool:
	print("\n[TEST 2] Testing ChunkManager coordinate transformations...")
	
	# (0, 0)
	var c0 := ChunkManager.get_chunk_coord(Vector2(0, 0))
	if c0 != Vector2i(0, 0):
		printerr("  FAIL: Expected chunk (0,0) for world pos (0,0), got ", c0)
		return false
		
	# Inside chunk 0: (1019, 1019) -> (0, 0)
	var c1 := ChunkManager.get_chunk_coord(Vector2(1019, 1019))
	if c1 != Vector2i(0, 0):
		printerr("  FAIL: Expected chunk (0,0) for world pos (1019,1019), got ", c1)
		return false
		
	# Boundary chunk 1: (1020, 1020) -> (1, 1)
	var c2 := ChunkManager.get_chunk_coord(Vector2(1020, 1020))
	if c2 != Vector2i(1, 1):
		printerr("  FAIL: Expected chunk (1,1) for world pos (1020,1020), got ", c2)
		return false
		
	# World center: (8160, 8160) -> (8, 8)
	var c3 := ChunkManager.get_chunk_coord(Vector2(8160, 8160))
	if c3 != Vector2i(8, 8):
		printerr("  FAIL: Expected chunk (8,8) for world pos (8160,8160), got ", c3)
		return false
		
	# World pos reverse calculation
	var wpos := ChunkManager.get_chunk_world_pos(Vector2i(2, 3))
	if wpos != Vector2(2040, 3060):
		printerr("  FAIL: Expected world pos (2040,3060) for chunk (2,3), got ", wpos)
		return false
		
	# Bounds rect check
	var rect := ChunkManager.get_chunk_bounds_rect(Vector2i(1, 2))
	if rect != Rect2(1020, 2040, 1020, 1020):
		printerr("  FAIL: Expected Rect2(1020, 2040, 1020, 1020), got ", rect)
		return false
		
	# Validity checks
	if not ChunkManager.is_valid_chunk_coord(Vector2i(0, 0)):
		printerr("  FAIL: (0,0) should be a valid chunk")
		return false
	if not ChunkManager.is_valid_chunk_coord(Vector2i(27, 27)):
		printerr("  FAIL: (27,27) should be a valid chunk in 28x28 world")
		return false
	if ChunkManager.is_valid_chunk_coord(Vector2i(-1, 0)):
		printerr("  FAIL: (-1,0) should be invalid")
		return false
	if ChunkManager.is_valid_chunk_coord(Vector2i(28, 8)):
		printerr("  FAIL: (28,8) should be invalid")
		return false
		
	print("  PASS: ChunkManager coordinate conversions and boundary checks passed.")
	return true

# ------------------------------------------------------------------------------
# TEST 3: Dynamic Chunk Loading / Unloading Signals
# ------------------------------------------------------------------------------
func test_chunk_streaming_signals() -> bool:
	print("\n[TEST 3] Testing dynamic chunk streaming and EventBus signals...")
	
	var cm := ChunkManager.new()
	cm.load_radius = 1 # 3x3 active chunks
	add_child(cm)
	
	var signal_data := {
		"loaded": [] as Array[Vector2i],
		"unloaded": [] as Array[Vector2i],
	}
	
	var on_loaded = func(coord: Vector2i):
		signal_data["loaded"].append(coord)
	var on_unloaded = func(coord: Vector2i):
		signal_data["unloaded"].append(coord)
		
	EventBus.chunk_loaded.connect(on_loaded)
	EventBus.chunk_unloaded.connect(on_unloaded)
	
	# Initial position at chunk (8, 8) -> pos (8160 + 500, 8160 + 500)
	cm.update_player_position(Vector2(8660, 8660), true)
	
	# Verify 9 chunks loaded
	if cm.get_active_chunk_count() != 9:
		printerr("  FAIL: Expected 9 active chunks for radius 1, got %d" % cm.get_active_chunk_count())
		cm.queue_free()
		return false
		
	if signal_data["loaded"].size() != 9:
		printerr("  FAIL: Expected 9 EventBus.chunk_loaded emissions, got %d" % signal_data["loaded"].size())
		cm.queue_free()
		return false
		
	if not cm.is_chunk_active(Vector2i(8, 8)):
		printerr("  FAIL: Chunk (8,8) should be active")
		cm.queue_free()
		return false
		
	if cm.is_chunk_active(Vector2i(0, 0)):
		printerr("  FAIL: Chunk (0,0) should NOT be active")
		cm.queue_free()
		return false
		
	# Move player east to chunk (9, 8) -> pos (9180 + 500, 8160 + 500)
	signal_data["loaded"].clear()
	signal_data["unloaded"].clear()
	cm.update_player_position(Vector2(9680, 8660))
	
	# Column x=7: (7,7), (7,8), (7,9) should be unloaded (3 chunks)
	# Column x=10: (10,7), (10,8), (10,9) should be loaded (3 chunks)
	if signal_data["unloaded"].size() != 3:
		printerr("  FAIL: Expected 3 unloaded chunks when moving east, got %d" % signal_data["unloaded"].size())
		cm.queue_free()
		return false
		
	if signal_data["loaded"].size() != 3:
		printerr("  FAIL: Expected 3 loaded chunks when moving east, got %d" % signal_data["loaded"].size())
		cm.queue_free()
		return false
		
	if cm.is_chunk_active(Vector2i(7, 8)):
		printerr("  FAIL: Chunk (7,8) should have been unloaded")
		cm.queue_free()
		return false
		
	if not cm.is_chunk_active(Vector2i(10, 8)):
		printerr("  FAIL: Chunk (10,8) should now be active")
		cm.queue_free()
		return false
		
	# Total active count remains 9
	if cm.get_active_chunk_count() != 9:
		printerr("  FAIL: Expected constant 9 active chunks, got %d" % cm.get_active_chunk_count())
		cm.queue_free()
		return false
		
	# Disconnect test listeners and clean up
	EventBus.chunk_loaded.disconnect(on_loaded)
	EventBus.chunk_unloaded.disconnect(on_unloaded)
	cm.queue_free()
	
	print("  PASS: Chunk streaming correctly loaded/unloaded 3x3 chunks and fired EventBus signals.")
	return true

# ------------------------------------------------------------------------------
# TEST 4: Location Culling & Node Processing Control
# ------------------------------------------------------------------------------
func test_location_culling() -> bool:
	print("\n[TEST 4] Testing location template culling and processing pause...")
	
	var ground = GroundScene.instantiate()
	ground.map_seed = 55566677
	add_child(ground)
	
	var cm := ChunkManager.new()
	cm.load_radius = 1
	cm.cull_distant_locations = true
	add_child(cm)
	
	# Setup chunk manager with ground
	cm.setup(null, ground)
	
	# Player at (2000, 2000) -> chunk (1, 1)
	cm.update_player_position(Vector2(2000, 2000), true)
	
	var loc_root := ground.get_node_or_null("Locations")
	if not loc_root:
		printerr("  FAIL: Missing Locations node")
		ground.queue_free()
		cm.queue_free()
		return false
		
	var active_nodes_count := 0
	var culled_nodes_count := 0
	
	for child in loc_root.get_children():
		var node := child as Node2D
		if not node:
			continue
		var chunk_coord := ChunkManager.get_chunk_coord(node.position + Vector2(16, 16))
		if cm.is_chunk_active(chunk_coord):
			if not node.visible or node.process_mode == Node.PROCESS_MODE_DISABLED:
				printerr("  FAIL: Node in active chunk %s was not enabled!" % str(chunk_coord))
				ground.queue_free()
				cm.queue_free()
				return false
			active_nodes_count += 1
		else:
			if node.visible or node.process_mode != Node.PROCESS_MODE_DISABLED:
				printerr("  FAIL: Node in distant chunk %s was not culled!" % str(chunk_coord))
				ground.queue_free()
				cm.queue_free()
				return false
			culled_nodes_count += 1
			
	print("  Location culling stats: %d active, %d culled (disabled/hidden)" % [active_nodes_count, culled_nodes_count])
	if culled_nodes_count == 0:
		printerr("  FAIL: Expected at least some distant location nodes to be culled!")
		ground.queue_free()
		cm.queue_free()
		return false
		
	ground.queue_free()
	cm.queue_free()
	print("  PASS: Location templates in distant chunks were successfully culled and disabled.")
	return true

# ------------------------------------------------------------------------------
# TEST 5: Full GameWorld Integration
# ------------------------------------------------------------------------------
func test_gameworld_chunking_integration() -> bool:
	print("\n[TEST 5] Testing full GameWorld chunk streaming integration...")
	
	var world = GameWorldScene.instantiate()
	add_child(world)
	
	if not world.chunk_manager:
		printerr("  FAIL: ChunkManager node missing on GameWorld")
		world.queue_free()
		return false
		
	if not world.player:
		printerr("  FAIL: Player node missing on GameWorld")
		world.queue_free()
		return false
		
	var player_chunk := ChunkManager.get_chunk_coord(world.player.global_position)
	if not world.chunk_manager.is_chunk_active(player_chunk):
		printerr("  FAIL: Player's current chunk %s is not active in GameWorld!" % str(player_chunk))
		world.queue_free()
		return false
		
	# Verify player's chunk is within the active set
	var active_chunks: Array = world.chunk_manager.get_active_chunks()
	if active_chunks.is_empty():
		printerr("  FAIL: Zero active chunks in GameWorld")
		world.queue_free()
		return false
		
	world.queue_free()
	print("  PASS: GameWorld initialized with ChunkManager and active player chunk.")
	return true
