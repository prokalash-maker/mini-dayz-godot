extends Node2D

## CivilianTent: Deployable Player Base Shelter & Storage in Mini DayZ
## Shields the player from rain/cold, provides persistent item storage,
## and can be packed back into an inventory item when empty.

@export var max_storage_slots: int = 8

var storage_items: Array[Item] = []
var _player_in_shelter: bool = false
var _last_rest_ms: int = -60000

@onready var sprite: Sprite2D = $Sprite2D
@onready var shelter_area: Area2D = $ShelterArea
@onready var interaction_area: Area2D = $InteractionArea

const TENT_TEX := preload("res://asset/images/environment/civilian_tent-sheet0.png")

func _ready() -> void:
	add_to_group("tents")
	add_to_group("shelters")
	sprite.texture = TENT_TEX
	
	if shelter_area:
		shelter_area.body_entered.connect(_on_shelter_entered)
		shelter_area.body_exited.connect(_on_shelter_exited)
		
	if interaction_area:
		interaction_area.body_entered.connect(_on_interact_entered)
		interaction_area.body_exited.connect(_on_interact_exited)
	if has_node("/root/SaveManager"):
		SaveManager.register_provider("tent_" + name, self)

func _exit_tree() -> void:
	if has_node("/root/SaveManager"):
		SaveManager.unregister_provider("tent_" + name)
	for item in storage_items:
		if is_instance_valid(item) and not item.is_inside_tree():
			item.queue_free()
	storage_items.clear()

func _on_shelter_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_shelter = true
		if "is_sheltered" in body:
			body.is_sheltered = true

func _on_shelter_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_shelter = false
		if "is_sheltered" in body:
			body.is_sheltered = false

func _on_interact_entered(body: Node2D) -> void:
	if body.is_in_group("player") and has_node("/root/EventBus"):
		var prompt := "[E] Tent (Items: %d) / Pack Up" % storage_items.size()
		EventBus.interaction_prompt_updated.emit(prompt)

func _on_interact_exited(body: Node2D) -> void:
	if body.is_in_group("player") and has_node("/root/EventBus"):
		EventBus.interaction_prompt_updated.emit("")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E):
		var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if is_instance_valid(player) and global_position.distance_to(player.global_position) < 80.0:
			_interact_with_tent(player)
			get_viewport().set_input_as_handled()

func rest_in_tent() -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _last_rest_ms < 30000:
		EventBus.status_message_announced.emit("Already rested recently.")
		return false
	_last_rest_ms = now
	if PlayerStatus:
		PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + 25.0)
		PlayerStatus.temperature = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.temperature + 20.0)
		PlayerStatus.stamina = PlayerStatus.max_stamina
	EventBus.status_message_announced.emit("Rested inside tent (+25 HP, +20 Warmth, Full Stamina).")
	return true

func _interact_with_tent(player: CharacterBody2D) -> void:
	# If tent has stored items, drop one into player's inventory
	if not storage_items.is_empty():
		var item: Item = storage_items.pop_back()
		if is_instance_valid(item):
			if not player.inventory.put_to_inventory(item, false):
				item.global_position = global_position + Vector2(randf_range(-16, 16), 30)
				get_parent().add_child.call_deferred(item)
			player.inventory.update_inventory_ui()
			if has_node("/root/AudioManager"):
				AudioManager.play_ui(AudioManager.SFX_GEAR_PICK)
			if has_node("/root/EventBus"):
				EventBus.interaction_prompt_updated.emit("[E] Tent (Items: %d)" % storage_items.size())
			return
	if PlayerStatus and (PlayerStatus.health < 90.0 or PlayerStatus.temperature < 70.0) and Time.get_ticks_msec() - _last_rest_ms >= 30000:
		rest_in_tent()
		return
	# If storage is empty and player is rested, pack up the tent!
	pack_up(player)

## Put item into tent storage
func store_item(item: Item) -> bool:
	if storage_items.size() >= max_storage_slots:
		return false
	storage_items.append(item)
	if item.get_parent():
		item.get_parent().remove_child(item)
	return true

## Pack tent back into inventory
func pack_up(player: CharacterBody2D) -> bool:
	if not storage_items.is_empty():
		return false
		
	var tent_item := ItemCreator.create_item_from_id(144) # civilian_tent (144)
	if is_instance_valid(player) and "inventory" in player:
		if not player.inventory.put_to_inventory(tent_item, false):
			tent_item.global_position = global_position
			get_parent().add_child.call_deferred(tent_item)
		player.inventory.update_inventory_ui()
		
	if has_node("/root/AudioManager"):
		AudioManager.play_tentpack()
		
	if has_node("/root/EventBus"):
		EventBus.interaction_prompt_updated.emit("")
		
	queue_free()
	return true

## Serialization for SaveManager
func serialize() -> Dictionary:
	var items_data: Array = []
	for item in storage_items:
		if is_instance_valid(item):
			var entry: Dictionary = {"id": item.get_item_id()}
			if item is NumberItem:
				entry["number"] = item.number
			elif "durability" in item:
				entry["durability"] = item.durability
			items_data.append(entry)
	return {
		"pos_x": global_position.x,
		"pos_y": global_position.y,
		"items": items_data
	}

func deserialize(data: Dictionary) -> void:
	global_position = Vector2(float(data.get("pos_x", global_position.x)), float(data.get("pos_y", global_position.y)))
	for old_it in storage_items:
		if is_instance_valid(old_it):
			old_it.queue_free()
	storage_items.clear()
	var items_data: Array = data.get("items", [])
	for entry in items_data:
		if entry is Dictionary and entry.has("id"):
			var it: Item = ItemCreator.create_item_from_id(int(entry["id"]))
			if is_instance_valid(it):
				if it is NumberItem and entry.has("number"):
					it.number = int(entry["number"])
				elif "durability" in it and entry.has("durability"):
					it.durability = float(entry["durability"])
				storage_items.append(it)
