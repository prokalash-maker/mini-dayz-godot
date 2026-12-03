extends Node2D

class_name FlareEntity

## FlareEntity: Road flare burning on ground for 45s.
## Emits bright red point light, smoke, audio, and periodically attracts zombies to its location.

@export var lifetime: float = 45.0
@export var lure_radius: float = 650.0

@onready var light: PointLight2D = $PointLight2D
@onready var particles: CPUParticles2D = $CPUParticles2D
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

var _lure_timer: float = 0.0

func _ready() -> void:
	if audio_player:
		audio_player.play()
	if particles:
		particles.emitting = true
	_lure_zombies()

func _process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		set_process(false)
		if particles:
			particles.emitting = false
		if light:
			light.enabled = false
		await get_tree().create_timer(1.0).timeout
		queue_free()
		return
		
	# Flicker red flare light
	if light:
		light.energy = 1.1 + randf_range(-0.25, 0.25)
		
	# Periodic flare noise and lure signal
	_lure_timer -= delta
	if _lure_timer <= 0.0:
		_lure_timer = 3.0
		_lure_zombies()

func _lure_zombies() -> void:
	EventBus.noise_emitted.emit(global_position, lure_radius, "flare")
	var ai_nodes: Array[Node] = get_tree().get_nodes_in_group("ai")
	for z in ai_nodes:
		if is_instance_valid(z) and z is Node2D:
			if z.get("faction") != "zombie" or z.get("is_dead") == true:
				continue
			if global_position.distance_to(z.global_position) <= lure_radius:
				if "target_last_known_pos" in z:
					z.target_last_known_pos = global_position
				if z.has_method("set_state") and "current_state" in z:
					if z.current_state != BaseAI.AIState.ATTACK:
						z.set_state(BaseAI.AIState.SEARCH)
