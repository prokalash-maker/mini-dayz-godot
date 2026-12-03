class_name PredatorSite
extends Node2D

## PredatorSite: Iconic Mini DayZ Secret Easter Egg
## A hidden forest clearing with eerie vocalizations (pred.ogg), cloaking effects,
## three-dot red targeting lasers, and a trophy cache containing the legendary Predator gear.

@export var max_health: float = 120.0
var health: float = 120.0
var is_triggered: bool = false
var is_defeated: bool = false

@onready var sprite: Sprite2D = $PredatorSprite
@onready var laser_dot1: Sprite2D = $Laser1
@onready var laser_dot2: Sprite2D = $Laser2
@onready var laser_dot3: Sprite2D = $Laser3
@onready var audio_player: AudioStreamPlayer2D = $AudioPlayer
@onready var detection_area: Area2D = $DetectionArea

func _ready() -> void:
	add_to_group("predator_site")
	if sprite:
		# Initially cloaked (semi-invisible)
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.05)
	_set_lasers_visible(false)
	
	if detection_area:
		detection_area.body_entered.connect(_on_body_entered)

func _set_lasers_visible(val: bool) -> void:
	if laser_dot1: laser_dot1.visible = val
	if laser_dot2: laser_dot2.visible = val
	if laser_dot3: laser_dot3.visible = val

func _on_body_entered(body: Node2D) -> void:
	if is_triggered or is_defeated:
		return
	if body.is_in_group("player"):
		is_triggered = true
		_trigger_encounter(body)

func _trigger_encounter(player: Node2D) -> void:
	is_triggered = true
	# Play iconic Predator roar / sound
	if audio_player:
		audio_player.play()
		
	# Controller rumble
	Input.start_joy_vibration(0, 0.5, 0.7, 0.5)
	
	EventBus.status_message_announced.emit("A chilling extraterrestrial growl echoes through the forest...")
	
	# Decloak
	if sprite:
		sprite.modulate.a = 0.95
	_set_lasers_visible(true)
		
	# Aim lasers at player
	if is_instance_valid(player):
		var diff := player.global_position - global_position
		if laser_dot1: laser_dot1.position = diff * 0.35 + Vector2(-3, -3)
		if laser_dot2: laser_dot2.position = diff * 0.35 + Vector2(3, -3)
		if laser_dot3: laser_dot3.position = diff * 0.35 + Vector2(0, 3)

func take_damage(amount: float, _attacker: Object = null) -> void:
	if is_defeated:
		return
	health -= amount
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.5, 0.4, 0.4, 1.0), 0.1)
		tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 0.95), 0.1)
		
	if health <= 0.0:
		_defeat()

func _defeat() -> void:
	is_defeated = true
	_set_lasers_visible(false)
	
	EventBus.status_message_announced.emit("The Predator vanished into thin air, leaving behind an alien trophy!")
	
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate:a", 0.0, 0.8)
		
	if has_node("/root/PerkManager"):
		PerkManager.add_score(200)
		
	# Spawn rare military trophies: Elite Gorka Helmet / Night Vision, Energy battery, NATO ammo
	var drop_parent := get_parent()
	if drop_parent:
		var helmet := ItemCreator.create_item_from_id(132) # NVG Night Vision Goggles
		if helmet:
			helmet.global_position = global_position + Vector2(8, 8)
			drop_parent.add_child(helmet)
			
		var ammo := ItemCreator.create_item_from_id(1) # 5.56x45 Ammo
		if ammo is NumberItem:
			ammo.number = 60
			ammo.global_position = global_position + Vector2(-8, 8)
			drop_parent.add_child(ammo)
			
		var battery := ItemCreator.create_item_from_id(85) # Battery
		if battery:
			battery.global_position = global_position + Vector2(0, -10)
			drop_parent.add_child(battery)
