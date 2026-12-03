extends BaseAI

class_name ZombieAI

## ZombieAI: Implements Mini DayZ zombie behaviors for Normal, Fast, Tank, and Screamer types.
## Manages melee attacks, screaming alert waves, directional sprites, audio, and loot drops.

enum ZombieType {
	NORMAL,
	FAST,
	TANK,
	SCREAMER
}

@export var zombie_type: ZombieType = ZombieType.NORMAL:
	set(val):
		zombie_type = val
		_apply_zombie_type_stats()
		if is_inside_tree() or is_instance_valid(sprite):
			_assign_sprite_texture()

@export var skin_variant: int = 1:
	set(val):
		skin_variant = val
		if is_inside_tree() or is_instance_valid(sprite):
			_assign_sprite_texture()

var audio_player: AudioStreamPlayer2D
var sprite: Sprite2D
var anim_timer: float = 0.0
var anim_frame_index: int = 0
var anim_fps: float = 8.0
var current_dir_idx: int = 0
var attack_anim_timer: float = 0.0

# Sound effects
var sound_spotted: Array[AudioStream] = []
var sound_attack: Array[AudioStream] = []

func _ready() -> void:
	faction = "zombie"
	_apply_zombie_type_stats()
	_setup_nodes()
	_load_sounds()
	super._ready()

func _apply_zombie_type_stats() -> void:
	match zombie_type:
		ZombieType.NORMAL:
			entity_name = "Zombie"
			max_health = 40.0
			walk_speed = 24.0
			run_speed = 52.0
			attack_range = 30.0
			attack_damage_min = 10.0
			attack_damage_max = 16.0
			attack_cooldown = 1.2
			hearing_range = 800.0
		ZombieType.FAST:
			entity_name = "Fast Zombie"
			max_health = 25.0
			walk_speed = 30.0
			run_speed = 65.0
			attack_range = 28.0
			attack_damage_min = 8.0
			attack_damage_max = 13.0
			attack_cooldown = 0.8
			hearing_range = 900.0
		ZombieType.TANK:
			entity_name = "Tank Zombie"
			max_health = 150.0
			walk_speed = 18.0
			run_speed = 42.0
			attack_range = 36.0
			attack_damage_min = 25.0
			attack_damage_max = 35.0
			attack_cooldown = 1.8
			hearing_range = 1000.0
		ZombieType.SCREAMER:
			entity_name = "Screamer Zombie"
			max_health = 30.0
			walk_speed = 26.0
			run_speed = 58.0
			attack_range = 28.0
			attack_damage_min = 8.0
			attack_damage_max = 12.0
			attack_cooldown = 1.4
			hearing_range = 900.0

func _setup_nodes() -> void:
	# Setup Collision Shape if not already in scene
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col:
		col = CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 8.0
		col.shape = circle
		add_child(col)
		
	# Setup Sprite
	sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		_assign_sprite_texture()
		add_child(sprite)
	else:
		_assign_sprite_texture()
		
	# Audio Player
	audio_player = get_node_or_null("AudioPlayer") as AudioStreamPlayer2D
	if not audio_player:
		audio_player = AudioStreamPlayer2D.new()
		audio_player.name = "AudioPlayer"
		audio_player.max_distance = 600.0
		audio_player.bus = "Master"
		add_child(audio_player)

func _assign_sprite_texture() -> void:
	if not sprite:
		return
	var texture_path := ""
	match zombie_type:
		ZombieType.NORMAL:
			var variant := clampi(skin_variant, 1, 8)
			texture_path = "res://asset/images/zed/zed_normal_skin%d.png" % variant
		ZombieType.FAST:
			var variant := clampi(skin_variant, 1, 3)
			texture_path = "res://asset/images/zed/zed_fast_skin%d.png" % variant
		ZombieType.TANK:
			texture_path = "res://asset/images/zed/zed_tank_skin.png"
		ZombieType.SCREAMER:
			texture_path = "res://asset/images/zed/zed_screamer.png"
			
	if ResourceLoader.exists(texture_path):
		var tex := load(texture_path) as Texture2D
		sprite.texture = tex
		var frame_w := 46 if zombie_type == ZombieType.TANK else 32
		var frame_h := 46 if zombie_type == ZombieType.TANK else 32
		sprite.hframes = maxi(1, int(tex.get_width() / frame_w))
		sprite.vframes = maxi(1, int(tex.get_height() / frame_h))
		sprite.frame = 0 # Idle down frame
		sprite.position = Vector2(0, -14 if zombie_type != ZombieType.TANK else -20)

func _load_sounds() -> void:
	for i in range(7):
		var spot_path := "res://asset/media/zed/spotted_%d.ogg" % i
		if ResourceLoader.exists(spot_path):
			sound_spotted.append(load(spot_path))
			
	for i in range(8):
		var atk_path := "res://asset/media/zed/attack_%d.ogg" % i
		if ResourceLoader.exists(atk_path):
			sound_attack.append(load(atk_path))

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_animate(delta)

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

## Animation frames calculation
func _animate(delta: float) -> void:
	if not sprite or current_state == AIState.DEAD:
		return
		
	current_dir_idx = _calc_dir_idx(facing_direction, current_dir_idx)
	var max_frame := (sprite.hframes * sprite.vframes) - 1
	if max_frame < 0:
		return
	
	# Attack animation priority
	if attack_anim_timer > 0.0:
		attack_anim_timer -= delta
		var base_pos := Vector2(0, -14 if zombie_type != ZombieType.TANK else -20)
		var lunge_dist := 8.0 * sin((attack_anim_timer / 0.35) * PI)
		sprite.position = base_pos + (facing_direction * lunge_dist)
		# Use authentic strike lunge frame (frame 1 of movement direction)
		# Row 1=Down(5), Row 2=Up(9), Row 3=Right(13), Row 4=Left(17)
		sprite.frame = clampi(((current_dir_idx + 1) * 4) + 1, 0, max_frame)
		return
		
	var base_pos := Vector2(0, -14 if zombie_type != ZombieType.TANK else -20)
	sprite.position = base_pos
		
	var is_moving := velocity.length() > 2.0
	if is_moving:
		anim_timer += delta * anim_fps
		anim_frame_index = int(anim_timer) % 4
		# Row 1=Down(4..7), Row 2=Up(8..11), Row 3=Right(12..15), Row 4=Left(16..19)
		sprite.frame = clampi(((current_dir_idx + 1) * 4) + anim_frame_index, 0, max_frame)
	else:
		anim_timer = 0.0
		# Row 0=Idle: Down=0, Up=1, Right=2, Left=3
		sprite.frame = clampi(current_dir_idx, 0, max_frame)

## Trigger scream or sound on target spotted
func _on_target_detected(target: Node2D) -> void:
	super._on_target_detected(target)
	
	if zombie_type == ZombieType.SCREAMER:
		# Alert all nearby zombies within 600px!
		EventBus.noise_emitted.emit(global_position, 600.0, "screamer")
		for z in get_tree().get_nodes_in_group("zombie"):
			if is_instance_valid(z) and z != self and z is BaseAI and z.current_state != AIState.DEAD:
				if global_position.distance_to(z.global_position) <= 600.0:
					if is_instance_valid(target):
						z.current_target = target
						z.target_last_known_pos = target.global_position
						z.set_state(AIState.CHASE)
					else:
						z.target_last_known_pos = global_position
						z.set_state(AIState.SEARCH)
		
	_play_random_sound(sound_spotted)

## Perform melee attack against player or target
func _perform_attack(target: Node2D) -> void:
	var damage := randf_range(attack_damage_min, attack_damage_max)
	attack_anim_timer = 0.35
	_play_random_sound(sound_attack)
	
	if target.has_method("take_damage"):
		target.take_damage(damage, self)
	elif "health" in target:
		target.health -= damage
		
	if target.get("last_hit_blocked") == true:
		return
	EventBus.entity_damaged.emit(target, damage, self)
	EventBus.melee_attacked.emit(global_position, facing_direction, damage)
	if target.is_in_group("player") and SurvivalSystem.instance:
		SurvivalSystem.instance.on_player_hit_by_zombie(damage)

func _play_random_sound(pool: Array[AudioStream]) -> void:
	if pool.is_empty() or not is_instance_valid(audio_player):
		return
	var sound: AudioStream = pool.pick_random()
	if sound and "loop" in sound:
		sound.set("loop", false)
	audio_player.stream = sound
	audio_player.play()

func _on_death() -> void:
	# Turn into corpse visual or spawn loot
	if sprite:
		# Fall down frame
		sprite.rotation = PI * 0.5
		sprite.modulate = Color(0.6, 0.6, 0.6, 0.8)
		
	_maybe_drop_loot()

func _maybe_drop_loot() -> void:
	# Military officers (skin 6), screamers, and tanks have a special chance to drop the Evacuation Keycard (Item 202)
	if (skin_variant == 6 or zombie_type == ZombieType.SCREAMER or zombie_type == ZombieType.TANK) and randf() < 0.20:
		var keycard := ItemCreator.create_item_from_id(202)
		if keycard:
			keycard.global_position = global_position
			get_parent().add_child(keycard)
			EventBus.item_dropped.emit({"id": 202, "name": "Evacuation Keycard"}, global_position)
			EventBus.status_message_announced.emit("A military zombie dropped an Evacuation Keycard!")
			return

	# 35% chance to drop loot
	if randf() > 0.35:
		return
		
	# Common zombie drops: Canned Beans (54), Tuna (55), Soda (57), 7.62 (3), 5.45 (0), Bandage (23)
	var drop_ids: Array[int] = [54, 55, 57, 3, 0, 23]
	var item_id: int = drop_ids.pick_random()
	var item := ItemCreator.create_item_from_id(item_id)
	if item:
		item.global_position = global_position
		get_parent().add_child(item)
		EventBus.item_dropped.emit({"id": item_id, "name": item.name}, global_position)
