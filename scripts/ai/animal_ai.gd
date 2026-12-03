extends BaseAI

class_name AnimalAI

## AnimalAI: Implements wildlife behaviors for Mini DayZ.
## Supports Prey (Deer, Rabbit) which graze and flee from threats,
## and Predators (Wolf) which hunt prey & players, attack with bite strikes,
## and flee when critically wounded (< 30% health).

enum AnimalType {
	DEER,
	WOLF,
	RABBIT
}

@export var animal_type: AnimalType = AnimalType.DEER:
	set(val):
		animal_type = val
		_apply_animal_type_stats()
		if is_inside_tree() or is_instance_valid(sprite):
			_assign_sprite_texture()

var audio_player: AudioStreamPlayer2D
var sprite: Sprite2D
var anim_timer: float = 0.0
var anim_fps: float = 7.0
var current_dir_idx: int = 0

var sound_spot: Array[AudioStream] = []
var sound_attack: Array[AudioStream] = []
var sound_flee: AudioStream = null
var _los_lost_timer: float = 0.0

func _ready() -> void:
	_apply_animal_type_stats()
	_setup_nodes()
	_load_sounds()
	super._ready()

func _apply_animal_type_stats() -> void:
	match animal_type:
		AnimalType.DEER:
			entity_name = "Deer"
			faction = "prey"
			max_health = 30.0
			walk_speed = 24.0
			run_speed = 82.0
			vision_range = 220.0
			hearing_range = 900.0
			attack_range = 0.0 # Peaceful
			attack_damage_min = 0.0
			attack_damage_max = 0.0
		AnimalType.RABBIT:
			entity_name = "Rabbit"
			faction = "prey"
			max_health = 15.0
			walk_speed = 20.0
			run_speed = 56.0
			vision_range = 160.0
			hearing_range = 700.0
			attack_range = 0.0
			attack_damage_min = 0.0
			attack_damage_max = 0.0
		AnimalType.WOLF:
			entity_name = "Wolf"
			faction = "predator"
			max_health = 45.0
			walk_speed = 30.0
			run_speed = 70.0
			vision_range = 260.0
			hearing_range = 900.0
			attack_range = 32.0
			attack_damage_min = 14.0
			attack_damage_max = 22.0
			attack_cooldown = 1.0

func _setup_nodes() -> void:
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col:
		col = CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 8.0 if animal_type != AnimalType.RABBIT else 5.0
		col.shape = circle
		add_child(col)
		
	sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		_assign_sprite_texture()
		add_child(sprite)
	else:
		_assign_sprite_texture()
		
	audio_player = get_node_or_null("AudioPlayer") as AudioStreamPlayer2D
	if not audio_player:
		audio_player = AudioStreamPlayer2D.new()
		audio_player.name = "AudioPlayer"
		audio_player.max_distance = 600.0
		add_child(audio_player)

func _assign_sprite_texture() -> void:
	if not sprite:
		return
	var texture_path := ""
	var fw := 32
	var fh := 32
	match animal_type:
		AnimalType.DEER:
			texture_path = "res://asset/images/animal/deer_skin.png"
			fw = 43
			fh = 43
		AnimalType.WOLF:
			texture_path = "res://asset/images/animal/wolf_skin.png"
			fw = 32
			fh = 32
		AnimalType.RABBIT:
			texture_path = "res://asset/images/animal/rabbit_skin.png"
			fw = 21
			fh = 21
	if ResourceLoader.exists(texture_path):
		var tex := load(texture_path) as Texture2D
		sprite.texture = tex
		sprite.hframes = maxi(1, int(tex.get_width() / fw))
		sprite.vframes = maxi(1, int(tex.get_height() / fh))
		sprite.frame = 0
		sprite.position = Vector2(0, -int(fh * 0.4))

func _load_sounds() -> void:
	if animal_type == AnimalType.WOLF:
		for i in range(1, 3):
			var sp := "res://asset/media/environment/wolf_spot_%d.ogg" % i
			if ResourceLoader.exists(sp):
				sound_spot.append(load(sp))
		for i in range(1, 4):
			var atk := "res://asset/media/environment/wolf_attack_%d.ogg" % i
			if ResourceLoader.exists(atk):
				sound_attack.append(load(atk))
	elif animal_type == AnimalType.DEER:
		var run_snd := "res://asset/media/environment/deer_run.ogg"
		if ResourceLoader.exists(run_snd):
			sound_flee = load(run_snd)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_animate(delta)

## Override perception scan for animals
func _scan_perception() -> void:
	if current_state == AIState.DEAD:
		return
		
	if faction == "prey":
		# Deer / Rabbit: scans for predators (wolves, zombies, players)
		var threats: Array[Node] = []
		threats.append_array(get_tree().get_nodes_in_group("player"))
		threats.append_array(get_tree().get_nodes_in_group("zombie"))
		threats.append_array(get_tree().get_nodes_in_group("predator"))
		
		for threat in threats:
			if not is_instance_valid(threat) or threat.is_queued_for_deletion() or not (threat is Node2D):
				continue
			var dist := global_position.distance_to((threat as Node2D).global_position)
			if dist <= vision_range and _has_line_of_sight((threat as Node2D).global_position, threat as Node2D):
				flee_threat = threat as Node2D
				if current_state != AIState.FLEE:
					set_state(AIState.FLEE)
					if sound_flee and is_instance_valid(audio_player):
						if "loop" in sound_flee:
							sound_flee.set("loop", false)
						audio_player.stream = sound_flee
						audio_player.play()
				return
	elif faction == "predator":
		# Wolf: flees if critically wounded
		if health <= (max_health * 0.3):
			if is_instance_valid(current_target) and not current_target.is_queued_for_deletion():
				flee_threat = current_target
			current_target = null
			set_state(AIState.FLEE)
			return
			
		# Hunts player or prey
		if is_instance_valid(current_target) and not current_target.is_queued_for_deletion():
			var tgt_dist: float = global_position.distance_to(current_target.global_position)
			if tgt_dist > vision_range * 1.6 or current_target.get("current_state") == AIState.DEAD or current_target.get("is_dead") == true:
				current_target = null
				_los_lost_timer = 0.0
				set_state(AIState.SEARCH)
				return
			if not _has_line_of_sight(current_target.global_position, current_target):
				_los_lost_timer += 0.08
				if _los_lost_timer >= 4.0:
					target_last_known_pos = current_target.global_position
					current_target = null
					_los_lost_timer = 0.0
					set_state(AIState.SEARCH)
			else:
				_los_lost_timer = 0.0
				target_last_known_pos = current_target.global_position
			return
			
		var potential_targets: Array[Node] = []
		potential_targets.append_array(get_tree().get_nodes_in_group("player"))
		potential_targets.append_array(get_tree().get_nodes_in_group("prey"))
		
		for target in potential_targets:
			if not is_instance_valid(target) or target.is_queued_for_deletion() or not (target is Node2D):
				continue
			var dist := global_position.distance_to((target as Node2D).global_position)
			if dist <= vision_range and _has_line_of_sight((target as Node2D).global_position, target as Node2D):
				_on_target_detected(target as Node2D)
				return

func _on_noise_emitted(origin: Vector2, radius: float, noise_type: String) -> void:
	if current_state == AIState.DEAD:
		return
	var dist := global_position.distance_to(origin)
	if dist <= minf(radius, hearing_range):
		if faction == "prey":
			# Prey flees away from any noise!
			target_last_known_pos = origin
			set_state(AIState.FLEE)
		else:
			super._on_noise_emitted(origin, radius, noise_type)

func _perform_attack(target: Node2D) -> void:
	if animal_type != AnimalType.WOLF:
		return
		
	var damage := randf_range(attack_damage_min, attack_damage_max)
	if not sound_attack.is_empty() and is_instance_valid(audio_player):
		var snd: AudioStream = sound_attack.pick_random()
		if snd and "loop" in snd:
			snd.set("loop", false)
		audio_player.stream = snd
		audio_player.play()
		
	if target.has_method("take_damage"):
		target.take_damage(damage, self)
	elif "health" in target:
		target.health -= damage
		
	if target.get("last_hit_blocked") == true:
		return
	EventBus.entity_damaged.emit(target, damage, self)
	if target.is_in_group("player") and SurvivalSystem.instance:
		SurvivalSystem.instance.on_player_hit_by_animal(damage)

func _calc_dir_idx(dir: Vector2, cur_idx: int) -> int:
	if dir.length_squared() < 0.01:
		return cur_idx
	var deg := rad_to_deg(dir.angle())
	const DEADZONE := 12.0
	if cur_idx == 0:
		if deg < (45.0 - DEADZONE) and deg > -(45.0 - DEADZONE):
			return 2
		elif deg > (135.0 + DEADZONE) or deg < -(135.0 + DEADZONE):
			return 3
		elif deg < -(45.0 + DEADZONE):
			return 1
		return 0
	elif cur_idx == 1:
		if deg > -(45.0 - DEADZONE) and deg < (45.0 - DEADZONE):
			return 2
		elif deg < -(135.0 - DEADZONE) or deg > (135.0 - DEADZONE):
			return 3
		elif deg > (45.0 + DEADZONE):
			return 0
		return 1
	elif cur_idx == 2:
		if deg > (45.0 + DEADZONE) and deg < (135.0 + DEADZONE):
			return 0
		elif deg < -(45.0 + DEADZONE) and deg > -(135.0 + DEADZONE):
			return 1
		elif absf(deg) > (135.0 + DEADZONE):
			return 3
		return 2
	else:
		if deg > (45.0 + DEADZONE) and deg < (135.0 - DEADZONE):
			return 0
		elif deg < -(45.0 + DEADZONE) and deg > -(135.0 - DEADZONE):
			return 1
		elif absf(deg) < (45.0 - DEADZONE):
			return 2
		return 3

func _animate(delta: float) -> void:
	if not sprite or current_state == AIState.DEAD:
		return
		
	current_dir_idx = _calc_dir_idx(facing_direction, current_dir_idx)
	var max_frame := (sprite.hframes * sprite.vframes) - 1
	if max_frame < 0:
		return
	var is_moving := velocity.length() > 2.0
	
	if is_moving:
		anim_timer += delta * anim_fps
		var frame := int(anim_timer) % 4
		# Row 1=Down(4..7), Row 2=Up(8..11), Row 3=Right(12..15), Row 4=Left(16..19)
		sprite.frame = clampi(((current_dir_idx + 1) * 4) + frame, 0, max_frame)
	else:
		anim_timer = 0.0
		# Row 0=Idle: Down=0, Up=1, Right=2, Left=3
		sprite.frame = clampi(current_dir_idx, 0, max_frame)

func _on_death() -> void:
	if sprite:
		sprite.rotation = PI * 0.5
		sprite.modulate = Color(0.6, 0.6, 0.6, 0.8)
		
	# Drop meat and pelts based on animal type
	var meat_id := 70 # Raw steak (for deer)
	if animal_type == AnimalType.RABBIT:
		meat_id = 70 # raw meat
	elif animal_type == AnimalType.WOLF:
		meat_id = 70 # raw steak
		
	var meat := ItemCreator.create_item_from_id(meat_id)
	if is_instance_valid(meat):
		meat.global_position = global_position
		get_parent().add_child.call_deferred(meat)
		EventBus.item_dropped.emit({"id": meat_id, "name": meat.name}, global_position)
