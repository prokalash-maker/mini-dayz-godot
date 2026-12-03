extends Node2D

class_name BiowasteZone

## BiowasteZone: Radioactive waste spill easter egg site from Mini DayZ.
## Emits toxic radiation and glows green.
## Entering without a Gasmask causes radiation damage and sickness.
## Contains rare hazardous loot container in the center.

@onready var radiation_area: Area2D = $RadiationArea
@onready var interaction_area: Area2D = $InteractionArea
@onready var point_light: PointLight2D = $PointLight2D

var is_looted: bool = false
var _player_in_rad: CharacterBody2D = null
var _player_in_loot: CharacterBody2D = null
var _rad_timer: float = 0.0

func _ready() -> void:
	add_to_group("secret_locations")
	if is_instance_valid(point_light) and point_light.texture == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 64
		tex.height = 64
		point_light.texture = tex
	if radiation_area:
		radiation_area.body_entered.connect(_on_rad_entered)
		radiation_area.body_exited.connect(_on_rad_exited)
	if interaction_area:
		interaction_area.body_entered.connect(_on_loot_entered)
		interaction_area.body_exited.connect(_on_loot_exited)

func _process(delta: float) -> void:
	if is_instance_valid(_player_in_rad):
		_rad_timer -= delta
		if _rad_timer <= 0.0:
			_rad_timer = 1.5
			_apply_radiation(_player_in_rad)

func _on_rad_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is CharacterBody2D:
		_player_in_rad = body

func _on_rad_exited(body: Node2D) -> void:
	if body == _player_in_rad:
		_player_in_rad = null

func _on_loot_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is CharacterBody2D:
		_player_in_loot = body

func _on_loot_exited(body: Node2D) -> void:
	if body == _player_in_loot:
		_player_in_loot = null

func _apply_radiation(player: CharacterBody2D) -> void:
	# Check if wearing gasmask (id 126 / 31)
	var has_gasmask := false
	if player.has_method("has_gasmask_equipped") and player.has_gasmask_equipped():
		has_gasmask = true
	elif "inventory" in player and is_instance_valid(player.inventory):
		var helmet: Item = player.inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET]
		if is_instance_valid(helmet):
			if helmet.global_id == 126 or helmet.get_item_id() == 31 or (helmet.resource and helmet.resource.item_name == "Gasmask"):
				has_gasmask = true
			
	if not has_gasmask:
		if player.has_method("take_damage"):
			player.take_damage(5.0, null)
		elif PlayerStatus:
			PlayerStatus.health = maxf(0.0, PlayerStatus.health - 5.0)
		if PlayerStatus:
			PlayerStatus.is_sick = true
		EventBus.noise_emitted.emit(global_position, 80.0, "geiger_click")

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_player_in_loot) and not is_looted:
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and event.keycode == KEY_E):
			loot_biowaste(_player_in_loot)
			get_viewport().set_input_as_handled()

func loot_biowaste(player: CharacterBody2D) -> void:
	if is_looted or not is_instance_valid(player):
		return
	is_looted = true
	
	# Loot table: NVG (132), Tetracycline (25), Saline bag (80), Heatpack (84)
	var rad_ids: Array[int] = [132, 25, 80, 84]
	var selected_id: int = rad_ids.pick_random()
	
	var reward: Item = ItemCreator.create_item_from_id(selected_id)
	if reward and "inventory" in player and is_instance_valid(player.inventory):
		var ok: bool = player.inventory.put_to_inventory(reward, false)
		if ok:
			EventBus.item_picked_up.emit(reward)
		else:
			reward.global_position = global_position + Vector2(0, 24)
			get_parent().add_child(reward)
			
	EventBus.noise_emitted.emit(global_position, 140.0, "rad_crate_open")
