extends Node2D

func _ready() -> void:
	print("--- Testing Full Playable GameWorld Integration ---")
	var world_scene: PackedScene = load("res://scenes/world/game_world.tscn")
	var world = world_scene.instantiate()
	add_child(world)
	print("GameWorld successfully instantiated and added to tree.")
	
	# Verify player and HUD
	var player = world.get_node_or_null("Entities/Player")
	assert(player != null, "Player should exist in GameWorld")
	assert(player.global_position != Vector2.ZERO, "Player should be positioned in settlement")
	
	var hud = world.get_node_or_null("CanvasLayer/HUD")
	assert(hud != null, "HUD should exist in GameWorld")
	
	var items = world.get_node_or_null("Entities/Items")
	assert(items != null, "Items container should exist")
	print("Items count spawned: ", items.get_child_count())
	assert(items.get_child_count() > 0, "Loot items should be spawned in world and near player")
	
	# Run for a few frames
	await get_tree().create_timer(0.5).timeout
	print("--- Full Playable GameWorld Test Passed! ---")
	get_tree().quit(0)
