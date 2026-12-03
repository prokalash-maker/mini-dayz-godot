extends Node2D

## Fireplace: Campfire entity in Mini DayZ
## Emits warmth, warm radial night lighting, plays crackling audio,
## cooks raw steaks and meats, and consumes wood fuel to stay lit.

@export var burn_time: float = 300.0 # 5 minutes

var is_lit: bool = true
var _player_in_warmth: bool = false
var _light_flicker_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var light: PointLight2D = $PointLight2D
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var particles: CPUParticles2D = $CPUParticles2D
@onready var warmth_area: Area2D = $WarmthArea
@onready var interact_area: Area2D = $InteractionArea

const TEX_ON := preload("res://asset/images/environment/fireplace-sheet0.png")
const TEX_OFF := preload("res://asset/images/environment/campfire_off-sheet0.png")

func _ready() -> void:
	add_to_group("fireplaces")
	sprite.texture = TEX_ON if is_lit else TEX_OFF
	light.enabled = is_lit
	particles.emitting = is_lit
	if is_lit and is_instance_valid(audio_player):
		audio_player.play()
		
	warmth_area.body_entered.connect(_on_warmth_entered)
	warmth_area.body_exited.connect(_on_warmth_exited)
	
	if interact_area:
		interact_area.body_entered.connect(_on_interact_entered)
		interact_area.body_exited.connect(_on_interact_exited)

func _process(delta: float) -> void:
	if not is_lit:
		return
		
	burn_time -= delta
	if burn_time <= 0.0:
		extinguish()
		return
		
	# Warm up player in range
	if _player_in_warmth and PlayerStatus:
		PlayerStatus.temperature = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.temperature + (15.0 * delta))
		
	# Light flickering animation
	_light_flicker_timer += delta * 10.0
	light.energy = 0.85 + (sin(_light_flicker_timer) * 0.12) + randf_range(-0.04, 0.04)

func ignite() -> void:
	is_lit = true
	burn_time = 300.0
	sprite.texture = TEX_ON
	light.enabled = true
	particles.emitting = true
	if is_instance_valid(audio_player) and not audio_player.playing:
		audio_player.play()
	if has_node("/root/AudioManager"):
		AudioManager.play_match_burn(global_position)

func extinguish() -> void:
	is_lit = false
	sprite.texture = TEX_OFF
	light.enabled = false
	particles.emitting = false
	if is_instance_valid(audio_player):
		audio_player.stop()

## Cook raw steaks, rabbit meat, and fish fillets from player's inventory
func cook_player_meat(player: Node2D) -> bool:
	if not is_lit:
		return false
	if not is_instance_valid(player) or not "inventory" in player:
		return false
		
	var inventory: PlayerInventory = player.inventory
	if not is_instance_valid(inventory):
		return false
		
	var cooked_any := false
	# Food ID mappings: raw -> cooked
	var meat_mappings := {
		70: 71, # raw_steak -> cooked_steak
		68: 69, # rabbit_meat -> cooked_rabbit_meat
		76: 71, # small_fish_fillet -> cooked_steak
		77: 71  # big_fish_fillet -> cooked_steak
	}
	
	for gear in inventory.equipment_slots:
		if is_instance_valid(gear) and gear is Gear:
			for i in range(gear.slots.size()):
				var item = gear.slots[i]
				if is_instance_valid(item) and item.get_item_id() in meat_mappings:
					var raw_id: int = item.get_item_id()
					var cooked_id: int = meat_mappings[raw_id]
					
					# Consume raw item
					if item is NumberItem and item.number > 1:
						item.number -= 1
					else:
						gear.slots[i] = null
						item.queue_free()
						
					# Create cooked item
					var cooked_item := ItemCreator.create_item_from_id(cooked_id)
					if not inventory.put_to_inventory(cooked_item, false):
						cooked_item.global_position = global_position + Vector2(randf_range(-16, 16), 16)
						get_parent().add_child.call_deferred(cooked_item)
						
					cooked_any = true
					break
			if cooked_any:
				break
				
	if cooked_any:
		if has_node("/root/AudioManager"):
			AudioManager.play_meat_cook(global_position)
		inventory.update_inventory_ui()
		return true
		
	return false

## Add wood fuel to extend burning time
func add_fuel(player: Node2D) -> bool:
	if not is_instance_valid(player) or not "inventory" in player:
		return false
	var inventory: PlayerInventory = player.inventory
	for gear in inventory.equipment_slots:
		if is_instance_valid(gear) and gear is Gear:
			for i in range(gear.slots.size()):
				var item = gear.slots[i]
				if is_instance_valid(item) and (item.get_item_id() == 15 or item.get_item_id() == 14): # wood_piles (15) or wood_sticks (14)
					if item is NumberItem and item.number > 1:
						item.number -= 1
					else:
						gear.slots[i] = null
						item.queue_free()
					burn_time += 180.0
					if not is_lit:
						ignite()
					inventory.update_inventory_ui()
					return true
	return false

func _on_warmth_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_warmth = true

func _on_warmth_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_warmth = false

func _on_interact_entered(body: Node2D) -> void:
	if body.is_in_group("player") and has_node("/root/EventBus"):
		var prompt := "[E] Cook Meat / Add Wood" if is_lit else "[E] Add Wood & Ignite"
		EventBus.interaction_prompt_updated.emit(prompt)

func _on_interact_exited(body: Node2D) -> void:
	if body.is_in_group("player") and has_node("/root/EventBus"):
		EventBus.interaction_prompt_updated.emit("")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E):
		var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if is_instance_valid(player) and global_position.distance_to(player.global_position) < 60.0:
			if not cook_player_meat(player):
				add_fuel(player)
