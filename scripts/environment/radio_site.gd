extends Node2D

class_name RadioSite

## RadioSite: DayZ Radio Monument (ee_dzr) easter egg from Mini DayZ.
## Derelict radio broadcasting dish & mast emitting atmospheric static and Morse signals.
## Provides communication equipment: Military Radio (ID 89), Battery (ID 85), and Wire/Tape.

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var audio_player: AudioStreamPlayer2D = $AudioPlayer2D

var is_looted: bool = false
var _player_in_range: CharacterBody2D = null

func _ready() -> void:
	add_to_group("secret_locations")
	if interaction_area:
		interaction_area.body_entered.connect(_on_player_entered)
		interaction_area.body_exited.connect(_on_player_exited)
	if audio_player:
		audio_player.play()

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is CharacterBody2D:
		_player_in_range = body
		if not is_looted:
			loot_radio(body)

func _on_player_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null

func loot_radio(_player: CharacterBody2D) -> void:
	if is_looted:
		return
	is_looted = true
	
	EventBus.status_message_announced.emit("You discovered the DayZ Radio Transmitter! Emergency broadcast tuned in.")
	
	var drop_parent := get_parent()
	if drop_parent:
		var radio_item := ItemCreator.create_item_from_id(89) # Radio
		if radio_item:
			radio_item.global_position = global_position + Vector2(16, 20)
			drop_parent.call_deferred("add_child", radio_item)
		var battery := ItemCreator.create_item_from_id(85) # Battery
		if battery:
			battery.global_position = global_position + Vector2(-16, 20)
			drop_parent.call_deferred("add_child", battery)
		var tape := ItemCreator.create_item_from_id(30) # Duct Tape
		if tape:
			tape.global_position = global_position + Vector2(0, 30)
			drop_parent.call_deferred("add_child", tape)
