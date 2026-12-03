extends StaticBody2D

class_name BunkerCrate

## BunkerCrate: Heavy reinforced military supply cache inside the underground bunker.
## Contains pristine high-tier firearms, body armor, and rare surgical medical supplies.

enum CrateType {
	WEAPONS = 0,
	ARMOR = 1,
	MEDICAL = 2
}

@export var crate_type: CrateType = CrateType.WEAPONS
@export var is_looted: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea

var _player_in_range: CharacterBody2D = null

func _ready() -> void:
	add_to_group("bunker_crates")
	interaction_area.body_entered.connect(func(b): if b.is_in_group("player"): _player_in_range = b; _update_prompt())
	interaction_area.body_exited.connect(func(b): if b == _player_in_range: _player_in_range = null; EventBus.interaction_prompt_updated.emit(""))

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_player_in_range) or is_looted:
		return
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E):
		loot_crate(_player_in_range)

func _update_prompt() -> void:
	if not is_instance_valid(_player_in_range):
		return
	if is_looted:
		EventBus.interaction_prompt_updated.emit("Empty Military Crate")
	else:
		EventBus.interaction_prompt_updated.emit("[E] Open Heavy Military Crate")

func loot_crate(p: CharacterBody2D) -> void:
	if is_looted:
		return
	is_looted = true
	
	if has_node("/root/AudioManager"):
		var open_sfx := load("res://asset/media/action/open_door_metal.ogg") as AudioStream
		if open_sfx:
			AudioManager.play_ui(open_sfx)
			
	var items_container: Node = p.get_parent()
	var spawn_pos: Vector2 = global_position + Vector2(0, 24)
	
	# Spawn items according to archetype
	match crate_type:
		CrateType.WEAPONS:
			# High-tier military firearms (VSS Vintorez ID 189, Mosin ID 178, SVD ID 187)
			var w_id: int = 189 if randf() < 0.35 else (178 if randf() < 0.65 else 187)
			ItemCreator.create_and_spawn_item(w_id, spawn_pos + Vector2(-16, 0), items_container)
			# Accompanying military ammo box (9x39 ID 6 for VSS, 7.62 ID 2 for Mosin/SVD)
			var ammo_id: int = 6 if w_id == 189 else 2
			ItemCreator.create_and_spawn_item(ammo_id, spawn_pos + Vector2(16, 0), items_container, 30)
			EventBus.status_message_announced.emit("Discovered Military Special-Ops Weapon Crate!")
			
		CrateType.ARMOR:
			# Armor / Optics: Kevlar Vest (140), High-Cap Vest (141), NVG (132), ACOG (36)
			var a_id: int = 140 if randf() < 0.5 else 141
			ItemCreator.create_and_spawn_item(a_id, spawn_pos + Vector2(-16, 0), items_container)
			ItemCreator.create_and_spawn_item(132 if randf() < 0.5 else 36, spawn_pos + Vector2(16, 0), items_container)
			EventBus.status_message_announced.emit("Discovered Military Tactical Gear & Optics Crate!")
			
		CrateType.MEDICAL:
			# Surgical supplies: Morphine (26), Blood Bag (81), Tetracycline (25)
			ItemCreator.create_and_spawn_item(26, spawn_pos + Vector2(-20, 0), items_container, 2)
			ItemCreator.create_and_spawn_item(81, spawn_pos + Vector2(0, 0), items_container, 1)
			ItemCreator.create_and_spawn_item(25, spawn_pos + Vector2(20, 0), items_container, 3)
			EventBus.status_message_announced.emit("Discovered Military Surgical Supplies Cache!")
			
	_update_prompt()
