extends Node2D

class_name MonolithSite

## MonolithSite: Mysterious Obelisk / Joy Block (ee_joy) easter egg from Mini DayZ.
## Hidden in deep pine woods. Glows with ethereal blue light.
## Touching the Monolith cures sickness/infection, restores warmth and body heat to 100%,
## awards +150 perk progression, and drops rare healing relics.

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var point_light: PointLight2D = $PointLight2D
@onready var audio_player: AudioStreamPlayer2D = $AudioPlayer2D

var is_activated: bool = false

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
	if interaction_area:
		interaction_area.body_entered.connect(_on_player_entered)

func _on_player_entered(body: Node2D) -> void:
	if is_activated:
		return
	if body.is_in_group("player"):
		activate_monolith(body)

func activate_monolith(player: Node2D) -> void:
	if is_activated:
		return
	is_activated = true
	
	if audio_player:
		audio_player.play()
		
	# Controller vibration / rumble feedback
	Input.start_joy_vibration(0, 0.4, 0.6, 0.6)
	
	EventBus.status_message_announced.emit("You touched the Monolith... A celestial warmth surges through your veins!")
	
	# Restore status
	if PlayerStatus:
		PlayerStatus.health = minf(100.0, PlayerStatus.health + 50.0)
		PlayerStatus.temperature = 100.0
		PlayerStatus.is_bleeding = false
		PlayerStatus.is_sick = false
		
	if has_node("/root/PerkManager"):
		PerkManager.add_score(150)
		
	# Spawn rare medical relics around the obelisk
	var drop_parent := get_parent()
	if drop_parent:
		var morph := ItemCreator.create_item_from_id(26) # Morphine
		if morph:
			morph.global_position = global_position + Vector2(16, 12)
			drop_parent.call_deferred("add_child", morph)
		var heatpack := ItemCreator.create_item_from_id(84) # Heat Pack
		if heatpack:
			heatpack.global_position = global_position + Vector2(-16, 12)
			drop_parent.call_deferred("add_child", heatpack)
			
	# Monolith pulse effect
	if point_light:
		var tw := create_tween()
		tw.tween_property(point_light, "energy", 2.5, 0.3)
		tw.tween_property(point_light, "energy", 1.0, 1.0)
