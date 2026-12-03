extends Node2D

class_name LandmineEntity

## LandmineEntity: Anti-personnel explosive mine from Mini DayZ.
## Deployed on ground. Arms after 2.0s delay.
## Detonates when stepped on by zombies or hostiles, dealing 220 damage in a 130px radius.

enum MineState {
	ARMING,
	ARMED,
	EXPLODED
}

@export var blast_damage: float = 220.0
@export var blast_radius: float = 130.0
@export var arm_time: float = 2.0

var current_state: MineState = MineState.ARMING
var _arm_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var trigger_area: Area2D = $TriggerArea
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

const TEX_BASE := preload("res://asset/images/landmine-sheet0.png")
const TEX_ARMED := preload("res://asset/images/landmine_deployed-sheet0.png")
const SFX_EXPLODE := preload("res://asset/media/weapon/f1_explode.ogg")

func _ready() -> void:
	add_to_group("mines")
	_arm_timer = arm_time
	if sprite:
		sprite.texture = TEX_BASE
	
	if trigger_area:
		trigger_area.body_entered.connect(_on_trigger_body_entered)

func _process(delta: float) -> void:
	if current_state == MineState.ARMING:
		_arm_timer -= delta
		if _arm_timer <= 0.0:
			current_state = MineState.ARMED
			if sprite:
				sprite.texture = TEX_ARMED
			EventBus.noise_emitted.emit(global_position, 80.0, "mine_arm")

func _on_trigger_body_entered(body: Node2D) -> void:
	if current_state != MineState.ARMED:
		return
	if not is_instance_valid(body) or body == self:
		return
		
	# Detonate if character steps on it
	if body.is_in_group("ai") or body.is_in_group("zombies") or body.is_in_group("animals") or body.is_in_group("player"):
		detonate()

func detonate() -> void:
	if current_state == MineState.EXPLODED:
		return
	current_state = MineState.EXPLODED
	
	if sprite:
		sprite.visible = false
		
	# Explosion Audio & Camera Shake
	if audio_player and SFX_EXPLODE:
		audio_player.stream = SFX_EXPLODE
		audio_player.play()
	
	if has_node("/root/PlatformManager"):
		PlatformManager.rumble(0, 0.45, 1.0, 0.9)
	EventBus.noise_emitted.emit(global_position, 1200.0, "explosion")
	
	# Blast damage to all nearby characters
	var targets: Array[Node] = []
	for grp in ["ai", "zombies", "animals", "player"]:
		for n in get_tree().get_nodes_in_group(grp):
			if not targets.has(n):
				targets.append(n)
	
	for t in targets:
		if is_instance_valid(t) and t is Node2D:
			var dist := global_position.distance_to(t.global_position)
			if dist <= blast_radius:
				var falloff := 1.0 - (dist / blast_radius) * 0.5
				var dmg := blast_damage * falloff
				if t.has_method("take_damage"):
					t.take_damage(dmg, null)
				elif t.is_in_group("player") and PlayerStatus:
					PlayerStatus.health = maxf(0.0, PlayerStatus.health - dmg)
					PlayerStatus.is_bleeding = true
	
	# Spawn visual explosion particle or ring
	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = 32
	particles.lifetime = 0.6
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 60.0
	particles.initial_velocity_max = 140.0
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 5.0
	particles.color = Color(1.0, 0.5, 0.1, 1.0)
	add_child(particles)
	
	await get_tree().create_timer(1.2).timeout
	queue_free()
