@tool
class_name ExtractionBoat
extends Node2D

@onready var interaction_area: InteractionArea = get_node_or_null("InteractionArea")
@onready var sprite: Sprite2D = get_node_or_null("Sprite")

const KEYCARD_ITEM_ID: int = 202

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("extraction_boat")

func interact_with_boat() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player = players[0]
	if not is_instance_valid(player) or not ("inventory" in player):
		return
	var inv: PlayerInventory = player.inventory
	
	if inv.has_item(KEYCARD_ITEM_ID):
		inv.consume_item(KEYCARD_ITEM_ID)
		
		GameState.islands_cleared += 1
		GameState.days_survived += 1
		EventBus.island_evacuated.emit(GameState.islands_cleared)
		if has_node("/root/CharacterManager"):
			CharacterManager.unlock_character("veteran")
		
		var world = get_tree().get_root().find_child("GameWorld", true, false)
		if world and world.has_method("evacuate_to_next_island"):
			EventBus.status_message_announced.emit("KEYCARD ACCEPTED! Evacuating to next island...")
			EventBus.interaction_prompt_updated.emit("Evacuating...")
			world.evacuate_to_next_island()
		else:
			var engine_sfx := load("res://asset/media/car/car_engine_start_volga.ogg") as AudioStream
			if engine_sfx and is_instance_valid(AudioManager):
				AudioManager.play_ui(engine_sfx)
			EventBus.status_message_announced.emit("KEYCARD ACCEPTED! Evacuating to next island...")
			EventBus.interaction_prompt_updated.emit("Evacuating...")
			SaveManager.save_character_profile(player)
	else:
		EventBus.status_message_announced.emit("LOCKED: Evacuation Keycard required! Search military/secret sites.")
