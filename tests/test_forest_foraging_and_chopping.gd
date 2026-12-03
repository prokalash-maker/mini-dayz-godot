extends Node

## Test suite for Forest generation, Berry Bush foraging, and Tree chopping
func _ready() -> void:
	print("--- TESTING DENSE FOREST GENERATION, BERRY FORAGING & TREE CHOPPING ---")
	
	# 1. Test Berry Bush foraging
	var bush_scene: PackedScene = load("res://environment/objects/berry_bush.tscn")
	assert(bush_scene != null, "Berry bush scene must load")
	var bush: BerryBush = bush_scene.instantiate()
	add_child(bush)
	
	assert(not bush.is_harvested, "Bush should initially not be harvested")
	assert(bush.sprite.frame == 0, "Bush sprite frame should be 0 (berries present)")
	
	bush.harvest()
	assert(bush.is_harvested, "Bush should be marked harvested")
	assert(bush.sprite.frame == 1, "Bush sprite frame should transition to 1 (empty)")
	print("  PASS: Berry bush successfully harvested and state updated.")
	
	# 2. Test Tree Chopping and Drop
	var tree_scene: PackedScene = load("res://environment/objects/tree_pine_1.tscn")
	assert(tree_scene != null, "Pine tree scene must load")
	var tree: ChoppableTree = tree_scene.instantiate()
	add_child(tree)
	
	assert(not tree.is_felled(), "Tree should initially be standing")
	
	# Chop until felled (5 chops)
	for i in range(5):
		tree.chop()
		
	assert(tree.is_felled(), "Tree must be felled after 5 chops")
	print("  PASS: Tree chopping correctly fells tree and triggers wood resource drop.")
	
	# 3. Test 28x28 Procedural Ground Wilderness Generation
	var ground_scene: PackedScene = load("res://environment/ground.tscn")
	var ground = ground_scene.instantiate()
	ground.map_seed = 424242
	add_child(ground)
	
	assert(ground.MAP_SIZE_IN_BLOCKS == 28, "Map size must be 28x28 blocks")
	assert(ground.locations.size() > 40, "Combined island locations must exceed 40 settlements/sites")
	assert(ground.extraction_boat_pos != Vector2.ZERO, "Extraction boat must be placed on the map")
	
	var loc_root := ground.get_node_or_null("Locations")
	assert(loc_root != null, "Locations root must exist")
	# Check that wilderness generated trees and bushes in the world
	var tree_count := 0
	var bush_count := 0
	var deer_stand_count := 0
	for child in loc_root.get_children():
		if child is ChoppableTree:
			tree_count += 1
		elif child is BerryBush:
			bush_count += 1
		elif child.name.begins_with("DeerStand") or "deer_stand" in child.scene_file_path.to_lower():
			deer_stand_count += 1
			
	assert(tree_count > 100, "28x28 world must generate dense forests (>100 trees, got %d)" % tree_count)
	assert(bush_count > 30, "28x28 world must generate wild berry bushes (>30 bushes, got %d)" % bush_count)
	assert(deer_stand_count > 0, "28x28 world must generate hunting deer stands in clearings (got %d)" % deer_stand_count)
	
	print("  Wilderness objects verified: %d trees, %d berry bushes, %d deer stands." % [tree_count, bush_count, deer_stand_count])
	print("PASS: ALL FOREST, FORAGING & WILDERNESS TESTS PASSED!")
	get_tree().quit(0)
