extends Node2D

class_name ThrownMolotov

## Thrown Molotov: flies towards target, shatters on impact and spawns a burning FirePatch.

var velocity: Vector2 = Vector2.ZERO
var target_dest: Vector2 = Vector2.ZERO
var start_pos: Vector2 = Vector2.ZERO
var total_dist: float = 0.0

const MOLOTOV_TEX := preload("res://asset/images/item/molotov.png")
const FIRE_PATCH_SCENE := preload("res://scenes/combat/fire_patch.tscn")

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	if sprite:
		sprite.texture = MOLOTOV_TEX

func setup_throw(from_pos: Vector2, to_pos: Vector2, speed: float = 260.0) -> void:
	global_position = from_pos
	start_pos = from_pos
	target_dest = to_pos
	total_dist = from_pos.distance_to(to_pos)
	var dir := from_pos.direction_to(to_pos)
	velocity = dir * speed

func _process(delta: float) -> void:
	global_position += velocity * delta
	if sprite:
		sprite.rotation += 12.0 * delta
		
	# Check if reached target destination
	if global_position.distance_to(start_pos) >= total_dist:
		shatter()

func shatter() -> void:
	set_process(false)
	var patch := FIRE_PATCH_SCENE.instantiate()
	patch.global_position = global_position
	get_parent().add_child(patch)
	queue_free()
