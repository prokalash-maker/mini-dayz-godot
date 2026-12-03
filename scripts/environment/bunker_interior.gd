extends Node2D

class_name BunkerInterior

## BunkerInterior: Subterranean military bunker complex.
## Features pitch darkness, backup power generator, toxic gas hazard corridors,
## high-tier military caches, and exit ladder to the surface.

@export var surface_return_pos: Vector2 = Vector2.ZERO
@export var generator_online: bool = false

@onready var spawn_point: Marker2D = $SpawnPoint
@onready var exit_ladder: Area2D = $ExitLadder
@onready var generator_area: Area2D = $Generator/InteractionArea
@onready var toxic_area: Area2D = $ToxicChamber/DamageArea
@onready var emergency_lights: Node2D = $EmergencyLights
@onready var main_lights: Node2D = $MainLights
@onready var toxic_particles: CPUParticles2D = $ToxicChamber/ToxicParticles

var _player_near_exit: CharacterBody2D = null
var _player_near_generator: CharacterBody2D = null
var _player_in_toxic: CharacterBody2D = null
var _toxic_tick_timer: float = 0.0

func _ready() -> void:
	add_to_group("bunker_interior")
	
	if exit_ladder:
		exit_ladder.body_entered.connect(func(b): if b.is_in_group("player"): _player_near_exit = b; EventBus.interaction_prompt_updated.emit("[E] Climb Ladder to Surface"))
		exit_ladder.body_exited.connect(func(b): if b == _player_near_exit: _player_near_exit = null; EventBus.interaction_prompt_updated.emit(""))
		
	if generator_area:
		generator_area.body_entered.connect(_on_generator_entered)
		generator_area.body_exited.connect(_on_generator_exited)
		
	if toxic_area:
		toxic_area.body_entered.connect(func(b): if b.is_in_group("player"): _player_in_toxic = b)
		toxic_area.body_exited.connect(func(b): if b == _player_in_toxic: _player_in_toxic = null)
		
	# Setup initial lighting state & ensure PointLight2D textures exist
	_ensure_point_light_textures()
	_update_lighting_state()
	
	if has_node("/root/SaveManager"):
		SaveManager.register_provider("bunker_interior", self)

func _exit_tree() -> void:
	if has_node("/root/SaveManager"):
		SaveManager.unregister_provider("bunker_interior")

func _ensure_point_light_textures() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	for node in find_children("*", "PointLight2D", true, false):
		if node is PointLight2D and node.texture == null:
			node.texture = tex

func _process(delta: float) -> void:
	# Toxic gas hazard processing
	if is_instance_valid(_player_in_toxic):
		_toxic_tick_timer -= delta
		if _toxic_tick_timer <= 0.0:
			_toxic_tick_timer = 1.0
			_process_toxic_damage(_player_in_toxic)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E):
		if is_instance_valid(_player_near_exit):
			_exit_to_surface(_player_near_exit)
			get_viewport().set_input_as_handled()
		elif is_instance_valid(_player_near_generator) and not generator_online:
			_start_generator()
			get_viewport().set_input_as_handled()

func _on_generator_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near_generator = body as CharacterBody2D
		if not generator_online:
			EventBus.interaction_prompt_updated.emit("[E] Start Backup Generator (Restore Illumination)")
		else:
			EventBus.interaction_prompt_updated.emit("Generator Online (Facility Functional)")

func _on_generator_exited(body: Node2D) -> void:
	if body == _player_near_generator:
		_player_near_generator = null
		EventBus.interaction_prompt_updated.emit("")

func _start_generator() -> void:
	generator_online = true
	_update_lighting_state()
	if has_node("/root/AudioManager"):
		var engine_sfx := load("res://asset/media/car/car_engine_start_uaz.ogg") as AudioStream
		if engine_sfx:
			AudioManager.play_ui(engine_sfx)
	EventBus.status_message_announced.emit("BUNKER GENERATOR ONLINE! Floodlights activated.")
	EventBus.interaction_prompt_updated.emit("Generator Online (Facility Functional)")

func _update_lighting_state() -> void:
	if main_lights:
		main_lights.visible = generator_online
	if emergency_lights:
		emergency_lights.visible = not generator_online

func _process_toxic_damage(p: CharacterBody2D) -> void:
	# Check if player has Gasmask (ID 126) equipped
	var inv: PlayerInventory = p.get_node_or_null("Inventory")
	var has_gasmask := false
	if inv:
		var helmet_slot = inv.equipment_slots[PlayerInventory.EquipmentType.HELMET]
		if is_instance_valid(helmet_slot) and helmet_slot.get_item_id() == 126:
			has_gasmask = true
			
	if not has_gasmask:
		if p.has_method("take_damage"):
			p.take_damage(8.0, null)
		if "status" in p and is_instance_valid(p.status):
			p.status.is_sick = true
		EventBus.interaction_prompt_updated.emit("WARNING: TOXIC LEAK! Gasmask (ID 126) Required!")
		if has_node("/root/AudioManager"):
			var rad_sfx := load("res://asset/media/effect/rad_high_1.ogg") as AudioStream
			if rad_sfx:
				AudioManager.play_ui(rad_sfx)

func _exit_to_surface(p: CharacterBody2D) -> void:
	if surface_return_pos != Vector2.ZERO:
		p.global_position = surface_return_pos
	else:
		var entrances := get_tree().get_nodes_in_group("bunker_entrances")
		if not entrances.is_empty():
			p.global_position = entrances[0].global_position + Vector2(0, 48)
	EventBus.status_message_announced.emit("Returned to surface from military bunker.")
	EventBus.interaction_prompt_updated.emit("")

# Serialization for SaveManager
func serialize() -> Dictionary:
	return {
		"generator_online": generator_online
	}

func deserialize(data: Dictionary) -> void:
	if data.has("generator_online"):
		generator_online = bool(data["generator_online"])
		_update_lighting_state()
