@tool
class_name Vehicle
extends StaticBody2D


@export
var color_count: int = 1
@export
var has_open_state: bool = false
var _color_row: int = 0
var _opened: bool = false
var gas_siphoned: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("wrecked_vehicles")

	var sprite := get_node_or_null("Sprite") as Sprite2D
	var effective_color_count := color_count
	if sprite:
		effective_color_count = mini(color_count, sprite.vframes)

	if effective_color_count > 1:
		_color_row = randi() % effective_color_count
	_update_frame()

func open() -> void:
	if not has_open_state or _opened:
		return
	_opened = true
	_update_frame()
	_spawn_siphon_area()

func _spawn_siphon_area() -> void:
	if gas_siphoned or has_node("FuelSiphonArea"):
		return
	var siphon_area := InteractionArea.new()
	siphon_area.name = "FuelSiphonArea"
	siphon_area.one_shot = true
	siphon_area.set_meta("siphon_vehicle", true)
	var sibling_area := get_node_or_null("SearchableInteraction") as Area2D
	if sibling_area:
		siphon_area.collision_layer = sibling_area.collision_layer
		siphon_area.collision_mask = sibling_area.collision_mask
		var src_shape := sibling_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if src_shape and src_shape.shape:
			var dup_shape := CollisionShape2D.new()
			dup_shape.shape = src_shape.shape
			dup_shape.position = src_shape.position
			siphon_area.add_child(dup_shape)
	if siphon_area.get_child_count() == 0:
		var col := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 28.0
		col.shape = circle
		siphon_area.add_child(col)
	siphon_area.interaction_inputted.connect(_on_siphon_interacted)
	add_child.call_deferred(siphon_area)

func _on_siphon_interacted() -> void:
	var tree := get_tree()
	if not tree:
		return
	var player := tree.get_first_node_in_group("player") as CharacterBody2D
	if is_instance_valid(player):
		siphon_gas(player)

func is_opened() -> bool:
	return _opened

func _update_frame() -> void:
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if not sprite:
		return
	var state_col := 1 if (_opened and has_open_state) else 0
	sprite.frame = _color_row * sprite.hframes + state_col

func siphon_gas(player: CharacterBody2D) -> bool:
	if gas_siphoned or not is_instance_valid(player):
		if gas_siphoned:
			EventBus.status_message_announced.emit("Fuel tank of this wreck is completely dry.")
		return false
	gas_siphoned = true
	var gas_item: Item = ItemCreator.create_item_from_id(31)
	if gas_item:
		if "inventory" in player and is_instance_valid(player.inventory) and player.inventory.put_to_inventory(gas_item, false):
			player.inventory.update_inventory_ui()
		elif get_parent():
			gas_item.global_position = global_position + Vector2(0, 24)
			get_parent().add_child.call_deferred(gas_item)
	if has_node("/root/AudioManager"):
		var refuel_sfx := load("res://asset/media/action/action_refuel_0.ogg") as AudioStream
		if refuel_sfx:
			AudioManager.play_ui(refuel_sfx)
	EventBus.status_message_announced.emit("Siphoned a Gasoline Canister from wrecked vehicle!")
	return true
