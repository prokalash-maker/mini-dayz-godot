extends Sprite2D

class_name Door

## Door: Interactive entrance/exit with boarding/barricading capabilities.
## Supports direct barricading with Wood Planks (ID 152) granting 180 HP defense.
## Blocks infected and absorbs attacks until shattered or dismantled.

var tween: Tween
var is_opened := false
var is_barricaded := false
var barricade_hp: float = 180.0
var max_barricade_hp: float = 180.0
var barricade_sprite: Sprite2D = null

const OBST_BARRICADE_TEX := preload("res://asset/images/environment/obst_barricade-sheet0.png")
const WOOD_CHIP_TEX := preload("res://asset/images/effect/eff_barricade_piece-sheet0.png")
const DESTROY_SFX_1 := preload("res://asset/media/effect/fence_destroy_1.ogg")
const DESTROY_SFX_2 := preload("res://asset/media/effect/fence_destroy_2.ogg")

func _ready() -> void:
	add_to_group("doors")
	
	if get_parent() and "transparency_changed" in get_parent():
		get_parent().transparency_changed.connect(func(value) -> void:
			self_modulate.a = value
		)
	
	if is_instance_valid(%StaticBody2D):
		%StaticBody2D.collision_layer = 2
		%StaticBody2D.collision_mask = 2
		%StaticBody2D.set_meta("door", self)
	
	if has_node("InteractionArea"):
		$InteractionArea.interaction_inputted.connect(_on_interaction)

func _on_interaction() -> void:
	if is_barricaded:
		var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
		dismantle(player)
		return
		
	toggle_door()

func toggle_door() -> void:
	if is_barricaded:
		return
		
	is_opened = not is_opened
	if is_instance_valid(%StaticBody2D):
		%StaticBody2D.collision_layer = 0 if is_opened else 2
		%StaticBody2D.collision_mask = 0 if is_opened else 2
		
	if has_node("%Door1"):
		%Door1.set_deferred("disabled", is_opened)
	if has_node("%Door2"):
		%Door2.set_deferred("disabled", is_opened)
		
	var audio_mgr = get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_door"):
		audio_mgr.play_door(is_opened, false, global_position)
		
	tween = create_tween()
	if has_node("%Door1"):
		tween.tween_property(%Door1, 'rotation', deg_to_rad(90 if is_opened else 0), 0)
	if has_node("%Door2"):
		tween.tween_property(%Door2, 'rotation', deg_to_rad(-90 if is_opened else 0), 0)
	tween.tween_property(self, 'frame', 1 if is_opened else 0, 0)
	tween.play()

## Barricade the door using wooden planks
func barricade(player: CharacterBody2D = null) -> bool:
	if is_barricaded:
		return false
		
	is_barricaded = true
	barricade_hp = max_barricade_hp
	add_to_group("barricades")
	
	if is_instance_valid(%StaticBody2D):
		%StaticBody2D.add_to_group("barricades")
		%StaticBody2D.collision_layer = 2
		%StaticBody2D.collision_mask = 2
		
	# Firmly close door if open
	is_opened = false
	frame = 0
	if has_node("%Door1"):
		%Door1.set_deferred("disabled", false)
		%Door1.rotation = 0
	if has_node("%Door2"):
		%Door2.set_deferred("disabled", false)
		%Door2.rotation = 0
		
	# Consume 1 wood piles kit from player if given
	if is_instance_valid(player) and "inventory" in player and is_instance_valid(player.inventory):
		player.inventory.consume_item(15, 1)
		
	# Attach visual barricade planks overlay across the door
	if not is_instance_valid(barricade_sprite):
		barricade_sprite = Sprite2D.new()
		barricade_sprite.name = "BarricadeOverlay"
		barricade_sprite.texture = OBST_BARRICADE_TEX
		barricade_sprite.z_index = 1
		barricade_sprite.scale = Vector2(0.65, 0.65)
		barricade_sprite.position = Vector2(8, 0)
		add_child(barricade_sprite)
		
	if has_node("/root/AudioManager"):
		var wood_sfx := load("res://asset/media/action/wood_2.ogg") as AudioStream
		if wood_sfx:
			AudioManager.play_ui(wood_sfx)
			
	EventBus.status_message_announced.emit("Door reinforced with wooden barricade (180 HP)!")
	return true

## Dismantle the wooden barricade and recover planks
func dismantle(player: CharacterBody2D = null) -> void:
	if not is_barricaded:
		return
		
	is_barricaded = false
	remove_from_group("barricades")
	if is_instance_valid(%StaticBody2D):
		%StaticBody2D.remove_from_group("barricades")
		
	if is_instance_valid(barricade_sprite):
		barricade_sprite.queue_free()
		barricade_sprite = null
		
	if has_node("/root/AudioManager"):
		var wood_sfx := load("res://asset/media/action/wood_1.ogg") as AudioStream
		if wood_sfx:
			AudioManager.play_ui(wood_sfx)
			
	var recovered: bool = false
	if is_instance_valid(player) and "inventory" in player and is_instance_valid(player.inventory):
		var plank_item = ItemCreator.create_item_from_id(15)
		if plank_item:
			recovered = player.inventory.put_to_inventory(plank_item, false)
			if not recovered:
				plank_item.queue_free()
			
	if not recovered:
		var items_node: Node = get_tree().get_root().find_child("Items", true, false)
		var drop_parent: Node = items_node if is_instance_valid(items_node) else get_parent()
		if drop_parent:
			ItemCreator.create_and_spawn_item(15, global_position + Vector2(0, 16), drop_parent, 1)
			
	EventBus.status_message_announced.emit("Dismantled door barricade and recovered wooden planks.")
	EventBus.interaction_prompt_updated.emit("")

## Receive damage from zombies or weapons
func take_damage(amount: float, _attacker: Node = null) -> void:
	if not is_barricaded:
		return
		
	barricade_hp -= amount
	_spawn_wood_chips(3)
	
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(DESTROY_SFX_1)
		
	if barricade_hp <= 0.0:
		shatter()

## Shatter barricade when depleted by infected attacks
func shatter() -> void:
	is_barricaded = false
	is_opened = true
	remove_from_group("barricades")
	if is_instance_valid(%StaticBody2D):
		%StaticBody2D.remove_from_group("barricades")
		%StaticBody2D.collision_layer = 0
	if has_node("%Door1"):
		%Door1.rotation = PI / 2
	if has_node("%Door2"):
		%Door2.rotation = -PI / 2
		
	if is_instance_valid(barricade_sprite):
		barricade_sprite.queue_free()
		barricade_sprite = null
		
	_spawn_wood_chips(8)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(DESTROY_SFX_2)
		
	EventBus.noise_emitted.emit(global_position, 300.0, "door_barricade_destroyed")
	EventBus.status_message_announced.emit("Door barricade smashed open by infected!")

func _spawn_wood_chips(count: int) -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	for i in range(count):
		var chip := Sprite2D.new()
		chip.texture = WOOD_CHIP_TEX
		chip.global_position = global_position + Vector2(randf_range(-10, 10), randf_range(-10, 10))
		chip.z_index = 2
		parent_node.add_child(chip)
		var t := chip.create_tween()
		var target_offset := Vector2(randf_range(-20, 20), randf_range(-20, 20))
		t.tween_property(chip, "position", chip.position + target_offset, 0.35).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(5.0)
		t.tween_property(chip, "modulate:a", 0.0, 1.5)
		t.tween_callback(chip.queue_free)
