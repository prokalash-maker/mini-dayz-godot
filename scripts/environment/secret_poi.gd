class_name SecretPOI
extends Node2D

## SecretPOI: Authentic Mini DayZ Secret Easter Egg Monuments
## Handles ee_joy (Monolith), ee_dzr (Radio Tower), ee_biowaste (Toxic Hazard), and ee_tank (T-72 Tank).

enum POIType {
	MONOLITH_JOY,
	RADIO_DZR,
	BIOWASTE,
	TANK_WRECK
}

@export var poi_type: POIType = POIType.MONOLITH_JOY

var is_looted: bool = false
var is_triggered: bool = false
var _rad_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var hazard_area: Area2D = $HazardArea
@onready var audio_player: AudioStreamPlayer2D = $AudioPlayer2D
@onready var light: PointLight2D = $PointLight2D

func _ready() -> void:
	add_to_group("secret_poi")
	if is_instance_valid(light) and light.texture == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 64
		tex.height = 64
		light.texture = tex
	_setup_poi()

func _setup_poi() -> void:
	match poi_type:
		POIType.MONOLITH_JOY:
			if sprite:
				sprite.texture = load("res://asset/images/environment/ee_joy-sheet0.png")
			if light:
				light.color = Color(0.4, 0.7, 1.0, 0.8)
				light.energy = 1.2
				light.visible = true
			if audio_player:
				audio_player.stream = load("res://asset/media/effect/md_achievment unlocked.ogg")
			if interaction_area:
				interaction_area.body_entered.connect(_on_monolith_entered)

		POIType.RADIO_DZR:
			if sprite:
				sprite.texture = load("res://asset/images/environment/ee_dzr-sheet0.png")
			if light:
				light.color = Color(1.0, 0.2, 0.2, 0.5)
				light.energy = 0.6
				light.visible = true
			if audio_player:
				audio_player.stream = load("res://asset/media/effect/radio_noise.ogg")
				audio_player.autoplay = true
				audio_player.max_distance = 350.0
				audio_player.play()
			if interaction_area:
				interaction_area.body_entered.connect(_on_radio_entered)

		POIType.BIOWASTE:
			if sprite:
				sprite.texture = load("res://asset/images/environment/ee_biowaste-sheet0.png")
			if light:
				light.color = Color(0.2, 1.0, 0.3, 0.7)
				light.energy = 0.9
				light.visible = true
			if audio_player:
				audio_player.stream = load("res://asset/media/effect/rad_med_1.ogg")
				audio_player.max_distance = 250.0
			if hazard_area:
				hazard_area.body_entered.connect(_on_hazard_entered)

		POIType.TANK_WRECK:
			if sprite:
				sprite.texture = load("res://asset/images/environment/ee_tank-sheet0.png")
			if light:
				light.visible = false
			if interaction_area:
				interaction_area.body_entered.connect(_on_tank_entered)

func _process(delta: float) -> void:
	if poi_type == POIType.BIOWASTE and is_instance_valid(hazard_area):
		_process_radiation(delta)

func _process_radiation(delta: float) -> void:
	_rad_timer += delta
	if _rad_timer < 1.5:
		return
	_rad_timer = 0.0
	
	var bodies := hazard_area.get_overlapping_bodies()
	for body in bodies:
		if body.is_in_group("player"):
			_apply_radiation(body)

func _apply_radiation(player: Node2D) -> void:
	# Check if player has Gasmask (ID 126) equipped in head slot
	var has_gasmask := false
	if "inventory" in player and is_instance_valid(player.inventory):
		var head_item = player.inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET]
		if is_instance_valid(head_item) and head_item.get_item_id() == 126:
			has_gasmask = true
			
	if audio_player and not audio_player.playing:
		audio_player.play()
		
	if has_gasmask:
		EventBus.status_message_announced.emit("Gasmask protects you from toxic radiation fumes.")
	else:
		EventBus.status_message_announced.emit("WARNING: Toxic radiation! You are taking damage without a Gasmask!")
		if player.has_method("take_damage"):
			player.take_damage(8, self)
		elif "health" in player:
			player.health = maxf(0.0, player.health - 8.0)

func _on_monolith_entered(body: Node2D) -> void:
	if is_triggered or not body.is_in_group("player"):
		return
	is_triggered = true
	
	if audio_player:
		audio_player.play()
		
	EventBus.status_message_announced.emit("You touched the mysterious Monolith... Extraterrestrial energy completely heals and warms you!")
	
	# Restore player body temperature, health, and add perk score
	if "temperature" in body:
		body.temperature = 100.0
	if "health" in body and "max_health" in body:
		body.health = body.max_health
	if "infection" in body:
		body.infection = 0.0
		
	if has_node("/root/PerkManager"):
		PerkManager.add_score(150)
		
	# Spawn rare relic drops around the monolith
	var drop_parent := get_parent()
	if drop_parent:
		var morph := ItemCreator.create_item_from_id(26) # Morphine
		if morph:
			morph.global_position = global_position + Vector2(16, 12)
			drop_parent.add_child(morph)
		var heatpack := ItemCreator.create_item_from_id(84) # Heat Pack
		if heatpack:
			heatpack.global_position = global_position + Vector2(-16, 12)
			drop_parent.add_child(heatpack)

func _on_radio_entered(body: Node2D) -> void:
	if is_looted or not body.is_in_group("player"):
		return
	is_looted = true
	
	EventBus.status_message_announced.emit("You discovered the DayZ Radio Transmitter! Signals echo through the static...")
	
	var drop_parent := get_parent()
	if drop_parent:
		var radio_item := ItemCreator.create_item_from_id(89) # Radio
		if radio_item:
			radio_item.global_position = global_position + Vector2(12, 16)
			drop_parent.add_child(radio_item)
		var battery := ItemCreator.create_item_from_id(85) # Battery
		if battery:
			battery.global_position = global_position + Vector2(-12, 16)
			drop_parent.add_child(battery)
		var tape := ItemCreator.create_item_from_id(30) # Duct tape
		if tape:
			tape.global_position = global_position + Vector2(0, 24)
			drop_parent.add_child(tape)

func _on_hazard_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_apply_radiation(body)
	if not is_looted:
		is_looted = true
		var drop_parent := get_parent()
		if drop_parent:
			var blood_bag := ItemCreator.create_item_from_id(81) # Blood Bag
			if blood_bag:
				blood_bag.global_position = global_position + Vector2(14, 14)
				drop_parent.add_child(blood_bag)
			var tetra := ItemCreator.create_item_from_id(25) # Tetracycline
			if tetra:
				tetra.global_position = global_position + Vector2(-14, 14)
				drop_parent.add_child(tetra)

func _on_tank_entered(body: Node2D) -> void:
	if is_looted or not body.is_in_group("player"):
		return
	is_looted = true
	
	EventBus.status_message_announced.emit("You secured an abandoned T-72 battle tank! Military caches looted.")
	
	var drop_parent := get_parent()
	if drop_parent:
		# Heavy military loot: SVD or RPK + Ammo + Heavy Soviet Vest
		var weapon := ItemCreator.create_item_from_id(187) # SVD
		if weapon:
			weapon.global_position = global_position + Vector2(24, 16)
			drop_parent.add_child(weapon)
		var vest := ItemCreator.create_item_from_id(142) # Soviet Vest
		if vest:
			vest.global_position = global_position + Vector2(-24, 16)
			drop_parent.add_child(vest)
		var ammo := ItemCreator.create_item_from_id(2) # 7.62x54R (or 7.62)
		if ammo is NumberItem:
			ammo.number = 40
			ammo.global_position = global_position + Vector2(0, 28)
			drop_parent.add_child(ammo)
