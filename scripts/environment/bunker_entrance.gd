extends StaticBody2D

class_name BunkerEntrance

## BunkerEntrance: Heavy reinforced concrete entrance to the subterranean military facility.
## Requires a Military Keycard (ID 202) or Car Battery (ID 85) to power the blast door hydraulics.
## Once opened, allows player to descend into the pitch-black underground bunker complex.

@export var is_opened: bool = false
@export var interior_spawn_pos: Vector2 = Vector2(35000, 35000)

@onready var sprite: Sprite2D = $Sprite2D
@onready var blast_door: Sprite2D = $BlastDoor
@onready var interaction_area: Area2D = $InteractionArea
@onready var audio_player: AudioStreamPlayer2D = $AudioPlayer2D

const BUNKER_DOOR_SFX := preload("res://asset/media/environment/bunker_door.ogg")

var _player_in_range: CharacterBody2D = null

func _ready() -> void:
	add_to_group("bunker_entrances")
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)
	
	if is_opened and blast_door:
		blast_door.position.x = 28.0 # Shifted open
		
	if has_node("/root/SaveManager"):
		SaveManager.register_provider("bunker_entrance", self)

func _exit_tree() -> void:
	if has_node("/root/SaveManager"):
		SaveManager.unregister_provider("bunker_entrance")

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = body as CharacterBody2D
		_update_prompt()

func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		EventBus.interaction_prompt_updated.emit("")

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_player_in_range):
		return
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E):
		_handle_interaction()
		get_viewport().set_input_as_handled()

func _update_prompt() -> void:
	if not is_instance_valid(_player_in_range):
		return
	if not is_opened:
		var has_key := _player_has_unlock_item(_player_in_range)
		if has_key:
			EventBus.interaction_prompt_updated.emit("[E] Unlock Bunker Blast Door (Keycard/Battery)")
		else:
			EventBus.interaction_prompt_updated.emit("Locked Blast Door (Requires Keycard or Battery)")
	else:
		EventBus.interaction_prompt_updated.emit("[E] Descend into Underground Bunker")

func _player_has_unlock_item(p: CharacterBody2D) -> bool:
	var inv: PlayerInventory = p.get_node_or_null("Inventory")
	if not inv:
		return false
	# Check for Keycard (ID 202) or Battery (ID 85)
	for slot in inv.equipment_slots:
		if is_instance_valid(slot):
			var id := slot.get_item_id()
			if id == 202 or id == 85:
				return true
			if slot is Gear:
				for sub in slot.slots:
					if is_instance_valid(sub) and (sub.get_item_id() == 202 or sub.get_item_id() == 85):
						return true
	return false

func _consume_unlock_item(p: CharacterBody2D) -> void:
	var inv: PlayerInventory = p.get_node_or_null("Inventory")
	if not inv:
		return
	for i in range(inv.equipment_slots.size()):
		var slot := inv.equipment_slots[i]
		if is_instance_valid(slot):
			if slot.get_item_id() == 202 or slot.get_item_id() == 85:
				inv.equipment_slots[i] = null
				slot.queue_free()
				inv.update_inventory_ui()
				return
			if slot is Gear:
				for j in range(slot.slots.size()):
					var sub = slot.slots[j]
					if is_instance_valid(sub) and (sub.get_item_id() == 202 or sub.get_item_id() == 85):
						slot.slots[j] = null
						sub.queue_free()
						inv.update_inventory_ui()
						return

func _handle_interaction() -> void:
	if not is_opened:
		if _player_has_unlock_item(_player_in_range):
			_consume_unlock_item(_player_in_range)
			unlock_bunker()
		else:
			EventBus.interaction_prompt_updated.emit("Terminal Error: Keycard or Battery needed!")
	else:
		enter_bunker(_player_in_range)

func unlock_bunker() -> void:
	is_opened = true
	if audio_player:
		audio_player.stream = BUNKER_DOOR_SFX
		audio_player.play()
	if blast_door:
		var tween := create_tween()
		tween.tween_property(blast_door, "position:x", 32.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	EventBus.status_message_announced.emit("BUNKER BLAST DOOR OPENED! Underground facility unlocked.")
	_update_prompt()

func enter_bunker(p: CharacterBody2D) -> void:
	if not is_instance_valid(p):
		return
	p.global_position = interior_spawn_pos
	EventBus.status_message_announced.emit("Descending into subterranean bunker... pitch darkness.")
	EventBus.interaction_prompt_updated.emit("")

# Serialization for SaveManager
func serialize() -> Dictionary:
	return {
		"is_opened": is_opened,
		"pos_x": global_position.x,
		"pos_y": global_position.y
	}

func deserialize(data: Dictionary) -> void:
	if data.has("is_opened"):
		is_opened = bool(data["is_opened"])
		if is_opened and blast_door:
			blast_door.position.x = 32.0
