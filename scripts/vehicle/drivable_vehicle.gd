class_name DrivableVehicle
extends CharacterBody2D

## DrivableVehicle: Authentic Mini DayZ Drivable & Repairable Vehicles (UAZ-469 and Volga GAZ-24)
## Supports repair with Car Toolbox / Duct Tape, refueling with Gasoline,
## realistic top-down driving physics, night headlights, zombie ramming, and trunk storage.

enum VehicleType {
	UAZ = 0,
	VOLGA = 1
}

signal vehicle_entered(vehicle: DrivableVehicle)
signal vehicle_exited(vehicle: DrivableVehicle)
signal fuel_changed(current: float, max_val: float)
signal condition_changed(current: float, max_val: float)

@export var vehicle_type: VehicleType = VehicleType.UAZ
@export var max_condition: float = 100.0
@export var condition: float = 40.0
@export var max_fuel: float = 100.0
@export var fuel: float = 30.0

# Vehicle handling parameters
var max_speed: float = 200.0
var acceleration: float = 280.0
var friction: float = 160.0
var turn_speed: float = 4.2
var reverse_speed: float = 75.0

var is_driving: bool = false
var driver: Player = null
var current_speed: float = 0.0
var target_angle: float = 0.0
var _player_in_range: Player = null
var _noise_timer: float = 0.0

# Persistent Trunk Storage (6 slots)
const TRUNK_SIZE: int = 6
var trunk_items: Array = []

@onready var sprite: Sprite2D = get_node_or_null("Sprite")
@onready var headlight: PointLight2D = get_node_or_null("Headlight")
@onready var engine_audio: AudioStreamPlayer2D = get_node_or_null("EngineAudio")
@onready var sfx_audio: AudioStreamPlayer2D = get_node_or_null("SfxAudio")
@onready var interaction_area: Area2D = get_node_or_null("InteractionArea")

func _ready() -> void:
	add_to_group("drivable_vehicle")
	add_to_group("vehicles")
	add_to_group("saveable")
	
	trunk_items.resize(TRUNK_SIZE)
	for i in range(TRUNK_SIZE):
		trunk_items[i] = null
		
	_apply_vehicle_stats()
	_update_visuals()
	
	if headlight:
		headlight.enabled = false
	if interaction_area:
		interaction_area.body_entered.connect(_on_interaction_entered)
		interaction_area.body_exited.connect(_on_interaction_exited)
	if has_node("/root/SaveManager"):
		SaveManager.register_provider("vehicle_" + name, self)

func _exit_tree() -> void:
	if has_node("/root/SaveManager"):
		SaveManager.unregister_provider("vehicle_" + name)

func _on_interaction_entered(body: Node2D) -> void:
	if not is_driving and body.is_in_group("player") and body is Player:
		_player_in_range = body as Player
		var prompt_btn: String = PlatformManager.get_action_prompt("interact") if is_instance_valid(PlatformManager) else "[E]"
		EventBus.interaction_prompt_updated.emit("%s Drive Vehicle (Fuel: %d%%, Cond: %d%%)" % [prompt_btn, int((fuel / max_fuel) * 100.0), int((condition / max_condition) * 100.0)])

func _on_interaction_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		if not is_driving:
			EventBus.interaction_prompt_updated.emit("")

func _apply_vehicle_stats() -> void:
	match vehicle_type:
		VehicleType.UAZ:
			max_speed = 195.0
			acceleration = 260.0
			friction = 180.0
			turn_speed = 3.8
		VehicleType.VOLGA:
			max_speed = 240.0
			acceleration = 320.0
			friction = 140.0
			turn_speed = 4.5

func _update_visuals() -> void:
	if not sprite:
		return
	if vehicle_type == VehicleType.UAZ:
		sprite.texture = load("res://asset/images/car/car_uaz_base-sheet0.png")
	else:
		sprite.texture = load("res://asset/images/car/car_volga_base-sheet0.png")

func _physics_process(delta: float) -> void:
	if not is_driving or not is_instance_valid(driver):
		# Decelerate when empty
		if velocity.length() > 2.0:
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
			move_and_slide()
		return
		
	# Synchronize driver position to follow vehicle
	driver.global_position = global_position
	
	# Check fuel starvation
	if fuel <= 0.0 or condition <= 0.0:
		_stall_engine()
		return
		
	# Driving Input (Supports Keyboard WASD / Arrows / Switch Analog Stick)
	var move_input := Vector2.ZERO
	if Input.is_action_pressed("move_up") or Input.is_action_pressed("ui_up"):
		move_input.y -= 1.0
	if Input.is_action_pressed("move_down") or Input.is_action_pressed("ui_down"):
		move_input.y += 1.0
	if Input.is_action_pressed("move_left") or Input.is_action_pressed("ui_left"):
		move_input.x -= 1.0
	if Input.is_action_pressed("move_right") or Input.is_action_pressed("ui_right"):
		move_input.x += 1.0
		
	# Gamepad Left Stick support
	var joy_vec := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joy_vec.length() > 0.15:
		move_input = joy_vec
		
	# Acceleration & Steering
	if move_input.length() > 0.15:
		var forward := Vector2.RIGHT.rotated(rotation)
		var desired_dir := move_input.normalized()
		var dot := forward.dot(desired_dir)
		
		# Rotate vehicle towards movement direction
		var angle_diff := wrapf(desired_dir.angle() - rotation, -PI, PI)
		rotation += clampf(angle_diff, -turn_speed * delta, turn_speed * delta)
		
		# Forward vs reverse
		if dot >= -0.2:
			current_speed = move_toward(current_speed, max_speed, acceleration * delta)
		else:
			current_speed = move_toward(current_speed, -reverse_speed, acceleration * 0.7 * delta)
			
		# Consume fuel over travel
		var fuel_drain := (absf(current_speed) / max_speed) * 0.45 * delta
		fuel = maxf(0.0, fuel - fuel_drain)
		fuel_changed.emit(fuel, max_fuel)
	else:
		current_speed = move_toward(current_speed, 0.0, friction * delta)
		
	velocity = Vector2.RIGHT.rotated(rotation) * current_speed
	var collision := move_and_collide(velocity * delta)
	
	# Ramming hostiles & collision physics
	if collision:
		var collider := collision.get_collider()
		if collider and is_instance_valid(collider):
			if collider.is_in_group("ai") or collider.has_method("take_damage"):
				_ram_hostile(collider, absf(current_speed))
			else:
				# Collided with world obstacle / tree / building
				if absf(current_speed) > 60.0:
					_crash_into_obstacle(absf(current_speed))
		velocity = velocity.slide(collision.get_normal())
		current_speed *= 0.5
		
	# Engine audio & zombie-attracting driving noise
	if engine_audio and engine_audio.playing:
		engine_audio.pitch_scale = lerpf(0.85, 1.45, clampf(absf(current_speed) / max_speed, 0.0, 1.0))
	if absf(current_speed) > 15.0:
		_noise_timer -= delta
		if _noise_timer <= 0.0:
			_noise_timer = 1.0
			EventBus.noise_emitted.emit(global_position, 550.0, "vehicle")
		
	# Headlight activation at night
	if headlight:
		var is_dark := false
		var dnc := get_tree().get_first_node_in_group("day_night_cycle")
		if dnc and dnc.has_method("is_night"):
			is_dark = dnc.is_night()
		headlight.enabled = is_dark

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E):
		if is_driving:
			exit_vehicle()
			get_viewport().set_input_as_handled()
		elif is_instance_valid(_player_in_range):
			if enter_vehicle(_player_in_range):
				get_viewport().set_input_as_handled()

func enter_vehicle(player: Player) -> bool:
	if is_driving or not is_instance_valid(player):
		return false
	if condition <= 0.0:
		EventBus.status_message_announced.emit("Vehicle is broken! Repair condition with a Car Toolbox or Duct Tape.")
		return false
	if fuel <= 0.0:
		EventBus.status_message_announced.emit("Fuel tank is empty! Refuel using a Gasoline Canister.")
		return false
		
	driver = player
	is_driving = true
	
	# Temporarily hide and disable player physics
	driver.visible = false
	driver.set_physics_process(false)
	driver.collision_layer = 0
	driver.collision_mask = 0
	
	# Start engine audio
	if engine_audio:
		var stream_path := "res://asset/media/car/car_engine_idle_uaz.ogg" if vehicle_type == VehicleType.UAZ else "res://asset/media/car/car_engine_idle_volga.ogg"
		engine_audio.stream = load(stream_path)
		engine_audio.play()
		
	if sfx_audio:
		var start_sfx := "res://asset/media/car/car_engine_start_uaz.ogg" if vehicle_type == VehicleType.UAZ else "res://asset/media/car/car_engine_start_volga.ogg"
		sfx_audio.stream = load(start_sfx)
		sfx_audio.play()
		
	vehicle_entered.emit(self)
	EventBus.status_message_announced.emit("Started engine! Drive with WASD/Left Stick. Press [E] to exit.")
	return true

func exit_vehicle() -> void:
	if not is_driving or not is_instance_valid(driver):
		return
		
	# Restore driver
	var exit_offset := Vector2.UP.rotated(rotation) * 36.0
	driver.global_position = global_position + exit_offset
	driver.visible = true
	driver.set_physics_process(true)
	driver.collision_layer = 1
	driver.collision_mask = 3
	
	if engine_audio:
		engine_audio.stop()
		
	if sfx_audio:
		var stop_sfx := "res://asset/media/car/car_engine_stop_uaz.ogg" if vehicle_type == VehicleType.UAZ else "res://asset/media/car/car_engine_stop_volga.ogg"
		sfx_audio.stream = load(stop_sfx)
		sfx_audio.play()
		
	if headlight:
		headlight.enabled = false
		
	var ex_driver = driver
	driver = null
	is_driving = false
	current_speed = 0.0
	velocity = Vector2.ZERO
	
	vehicle_exited.emit(self)
	EventBus.status_message_announced.emit("Exited vehicle.")

func _stall_engine() -> void:
	if sfx_audio:
		var stop_sfx := "res://asset/media/car/car_engine_stop_uaz.ogg" if vehicle_type == VehicleType.UAZ else "res://asset/media/car/car_engine_stop_volga.ogg"
		sfx_audio.stream = load(stop_sfx)
		sfx_audio.play()
	if engine_audio:
		engine_audio.stop()
	EventBus.status_message_announced.emit("Engine stalled! Check fuel and vehicle condition.")
	exit_vehicle()

func refuel(amount: float) -> void:
	fuel = clampf(fuel + amount, 0.0, max_fuel)
	fuel_changed.emit(fuel, max_fuel)
	if sfx_audio:
		sfx_audio.stream = load("res://asset/media/action/action_refuel_0.ogg") if ResourceLoader.exists("res://asset/media/action/action_refuel_0.ogg") else null
		if sfx_audio.stream:
			sfx_audio.play()
	EventBus.status_message_announced.emit("Vehicle refueled! Tank at %.0f%%" % ((fuel / max_fuel) * 100.0))

func repair(amount: float) -> void:
	condition = clampf(condition + amount, 0.0, max_condition)
	condition_changed.emit(condition, max_condition)
	if is_instance_valid(AudioManager):
		AudioManager.play_ui(AudioManager.SFX_CRAFTING)
	EventBus.status_message_announced.emit("Vehicle repaired! Condition at %.0f%%" % ((condition / max_condition) * 100.0))

func _ram_hostile(target: Object, impact_speed: float) -> void:
	if impact_speed < 40.0:
		return
	var dmg: int = int(impact_speed * 1.1)
	if target.has_method("take_damage"):
		target.take_damage(dmg, self)
		
	if sfx_audio:
		var crash_sfx := load("res://asset/media/car/car_crash_1.ogg") as AudioStream
		if crash_sfx:
			sfx_audio.stream = crash_sfx
			sfx_audio.play()
			
	# Controller vibration on impact
	Input.start_joy_vibration(0, 0.6, 0.8, 0.25)
	
	# Car takes slight impact damage
	condition = maxf(0.0, condition - 2.0)
	condition_changed.emit(condition, max_condition)
	EventBus.status_message_announced.emit("RAMMED TARGET! (Dealt %d damage)" % dmg)

func _crash_into_obstacle(impact_speed: float) -> void:
	if sfx_audio:
		var crash_sfx := load("res://asset/media/car/car_crash_wood.ogg") as AudioStream
		if crash_sfx:
			sfx_audio.stream = crash_sfx
			sfx_audio.play()
	Input.start_joy_vibration(0, 0.8, 0.9, 0.3)
	var dmg_taken := clampf(impact_speed * 0.06, 3.0, 15.0)
	condition = maxf(0.0, condition - dmg_taken)
	condition_changed.emit(condition, max_condition)

# --- Serialization ---
func serialize() -> Dictionary:
	return {
		"type": int(vehicle_type),
		"condition": condition,
		"fuel": fuel,
		"x": global_position.x,
		"y": global_position.y,
		"rotation": rotation
	}

func deserialize(data: Dictionary) -> void:
	vehicle_type = data.get("type", VehicleType.UAZ) as VehicleType
	condition = data.get("condition", 40.0)
	fuel = data.get("fuel", 30.0)
	global_position = Vector2(data.get("x", global_position.x), data.get("y", global_position.y))
	rotation = data.get("rotation", 0.0)
	_apply_vehicle_stats()
	_update_visuals()
