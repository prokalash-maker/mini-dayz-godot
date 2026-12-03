extends Node2D

class_name FirePatch

## FirePatch: Ground fire created by Molotov. Burns for 10s, deals continuous damage and emits light/noise.

@export var duration: float = 10.0
@export var damage_per_sec: float = 35.0
@export var radius: float = 65.0

@onready var particles: CPUParticles2D = $CPUParticles2D
@onready var light: PointLight2D = $PointLight2D
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

var _tick_timer: float = 0.0

func _ready() -> void:
	if audio_player:
		audio_player.play()
	if particles:
		particles.emitting = true
	EventBus.noise_emitted.emit(global_position, 400.0, "fire")

func _process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		set_process(false)
		if particles:
			particles.emitting = false
		if light:
			light.enabled = false
		await get_tree().create_timer(1.0).timeout
		queue_free()
		return
		
	# Flicker light
	if light:
		light.energy = 0.8 + randf_range(-0.15, 0.15)
		
	# Damage tick every 0.5s
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = 0.5
		_apply_burn_damage(damage_per_sec * 0.5)

func _apply_burn_damage(dmg: float) -> void:
	var targets: Array[Node] = []
	targets.append_array(get_tree().get_nodes_in_group("ai"))
	targets.append_array(get_tree().get_nodes_in_group("player"))
	for t in targets:
		if is_instance_valid(t) and t is Node2D:
			if global_position.distance_to(t.global_position) <= radius:
				if t.has_method("take_damage"):
					t.take_damage(dmg, null)
				elif "status" in t and t.status:
					t.status.health -= dmg
