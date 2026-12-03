extends Node2D

class_name ThrownGrenade

## Thrown F-1 Grenade: flies towards target, fuse ticks for 2.5s, then explodes with lethal AOE damage.

@export var fuse_time: float = 2.5
@export var damage_radius: float = 140.0
@export var max_damage: float = 180.0

var velocity: Vector2 = Vector2.ZERO
var friction: float = 4.0

const GRENADE_TEX := preload("res://asset/images/item/f1_grenade.png")
const SOUND_EXPLODE := preload("res://asset/media/weapon/f1_explode.ogg")

@onready var sprite: Sprite2D = $Sprite2D
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var particles: CPUParticles2D = $CPUParticles2D

func _ready() -> void:
	if sprite:
		sprite.texture = GRENADE_TEX
	if audio_player:
		audio_player.stream = SOUND_EXPLODE

func setup_throw(start_pos: Vector2, throw_dir: Vector2, speed: float = 240.0) -> void:
	global_position = start_pos
	velocity = throw_dir.normalized() * speed

func _process(delta: float) -> void:
	if velocity.length() > 2.0:
		global_position += velocity * delta
		velocity = velocity.move_toward(Vector2.ZERO, velocity.length() * friction * delta)
		if sprite:
			sprite.rotation += 10.0 * delta
	
	fuse_time -= delta
	if fuse_time <= 0.0:
		detonate()

func detonate() -> void:
	set_process(false)
	if sprite:
		sprite.visible = false
	
	if particles:
		particles.emitting = true
	
	if audio_player:
		audio_player.play()
		
	# Screen shake & rumble
	if has_node("/root/PlatformManager"):
		PlatformManager.rumble(0, 0.35, 1.0, 0.8)
		
	# Noise lures zombies
	EventBus.noise_emitted.emit(global_position, 1200.0, "explosion")
	
	# AOE Damage to all AI (zombies/bandits/animals)
	var targets: Array[Node] = get_tree().get_nodes_in_group("ai")
	for t in targets:
		if is_instance_valid(t) and t is Node2D:
			var dist := global_position.distance_to(t.global_position)
			if dist <= damage_radius:
				var falloff := 1.0 - (dist / damage_radius)
				var dmg := max_damage * falloff
				if t.has_method("take_damage"):
					t.take_damage(dmg, null)
	
	# Damage player if caught in blast
	var players := get_tree().get_nodes_in_group("player")
	for p in players:
		if is_instance_valid(p) and p is Node2D:
			var dist := global_position.distance_to(p.global_position)
			if dist <= damage_radius:
				var falloff := 1.0 - (dist / damage_radius)
				var dmg := max_damage * falloff * 0.75
				if p.has_method("take_damage"):
					p.take_damage(dmg)
				elif "status" in p and p.status:
					p.status.health -= dmg
	
	await get_tree().create_timer(1.2).timeout
	queue_free()
