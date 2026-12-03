extends BaseAI

class_name BanditAI

## BanditAI: Hostile armed human survivor.
## Features tactical ranged combat (spacing, kiting, cover-seeking),
## weapon reload, melee fallback, retreat when heavily injured, and weapon drops on death.

enum BanditWeaponType {
	PISTOL,
	SHOTGUN,
	RIFLE,
	MELEE
}

@export var weapon_type: BanditWeaponType = BanditWeaponType.PISTOL:
	set(val):
		weapon_type = val
		if is_inside_tree() or is_instance_valid(sprite):
			_setup_weapon()
@export var weapon_item_id: int = 191 # Kolt 1911 by default

var equipped_weapon: Item = null
var ideal_combat_dist_min: float = 120.0
var ideal_combat_dist_max: float = 220.0

var sprite: Sprite2D
var weapon_sprite: Sprite2D
var audio_player: AudioStreamPlayer2D
var anim_timer: float = 0.0
var anim_fps: float = 8.0
var current_dir_idx: int = 0

func _ready() -> void:
	entity_name = "Bandit"
	faction = "bandit"
	max_health = 70.0
	walk_speed = 28.0
	run_speed = 60.0
	vision_range = 300.0
	hearing_range = 950.0
	
	_setup_nodes()
	_setup_weapon()
	super._ready()

func _exit_tree() -> void:
	super._exit_tree()
	if is_instance_valid(equipped_weapon) and not equipped_weapon.is_inside_tree():
		if equipped_weapon is RangedWeapon and is_instance_valid(equipped_weapon.round) and not equipped_weapon.round.is_inside_tree():
			equipped_weapon.round.queue_free()
		equipped_weapon.queue_free()
		equipped_weapon = null

func _setup_nodes() -> void:
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col:
		col = CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 8.0
		col.shape = circle
		add_child(col)
		
	sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		add_child(sprite)
	_assign_sprite_texture()

	weapon_sprite = get_node_or_null("WeaponSprite") as Sprite2D
	if not weapon_sprite:
		weapon_sprite = Sprite2D.new()
		weapon_sprite.name = "WeaponSprite"
		add_child(weapon_sprite)
		
	audio_player = get_node_or_null("AudioPlayer") as AudioStreamPlayer2D
	if not audio_player:
		audio_player = AudioStreamPlayer2D.new()
		audio_player.name = "AudioPlayer"
		audio_player.max_distance = 800.0
		add_child(audio_player)

func _assign_sprite_texture() -> void:
	if not sprite:
		return
	var tex_path := "res://asset/images/character/player_skin/player_skin_bandit.png"
	if ResourceLoader.exists(tex_path):
		var tex := load(tex_path) as Texture2D
		sprite.texture = tex
		sprite.hframes = 4
		sprite.vframes = maxi(1, int(tex.get_height() / 32))
		sprite.frame = 0 # Idle down
		sprite.position = Vector2(0, -14)

func _setup_weapon() -> void:
	match weapon_type:
		BanditWeaponType.PISTOL:
			weapon_item_id = 191 # Kolt 1911
			attack_range = 280.0
			attack_cooldown = 1.1
			ideal_combat_dist_min = 120.0
			ideal_combat_dist_max = 220.0
		BanditWeaponType.SHOTGUN:
			weapon_item_id = 172 # Izh-43 Double-Barrel Shotgun
			attack_range = 200.0
			attack_cooldown = 1.6
			ideal_combat_dist_min = 80.0
			ideal_combat_dist_max = 160.0
		BanditWeaponType.RIFLE:
			weapon_item_id = 181 # Repeater Rifle
			attack_range = 350.0
			attack_cooldown = 1.4
			ideal_combat_dist_min = 160.0
			ideal_combat_dist_max = 300.0
		BanditWeaponType.MELEE:
			weapon_item_id = 151 # Hatchet
			attack_range = 34.0
			attack_cooldown = 1.0
			ideal_combat_dist_min = 0.0
			ideal_combat_dist_max = 30.0

	equipped_weapon = ItemCreator.create_item_from_id(weapon_item_id)
	if equipped_weapon is RangedWeapon:
		# Provide initial ammo
		var ammo_types := (equipped_weapon as RangedWeapon).get_resource().ammo_type
		var ammo_id: int = ammo_types[0] if not ammo_types.is_empty() else 9
		var ammo := ItemCreator.create_item_from_id(ammo_id)
		if ammo is NumberItem:
			ammo.number = (equipped_weapon as RangedWeapon).get_resource().mag_size
			(equipped_weapon as RangedWeapon).reload(ammo as NumberItem)
		if is_instance_valid(ammo):
			ammo.queue_free()

	_setup_weapon_visual()

func _setup_weapon_visual() -> void:
	if not weapon_sprite:
		return
	if is_instance_valid(equipped_weapon) and equipped_weapon.resource and equipped_weapon.resource.texture:
		var tex: Texture2D = equipped_weapon.resource.texture
		weapon_sprite.texture = tex
		weapon_sprite.position = Vector2(0, -14)
		weapon_sprite.hframes = 4
		weapon_sprite.vframes = maxi(1, int(tex.get_height() / 32))
		weapon_sprite.visible = true
	else:
		weapon_sprite.texture = null
		weapon_sprite.visible = false

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_animate(delta)

## Tactical positioning in chase / combat
func _process_chase(delta: float) -> void:
	if not is_instance_valid(current_target):
		set_state(AIState.SEARCH)
		return
		
	var dist := global_position.distance_to(current_target.global_position)
	var dir_to_target := global_position.direction_to(current_target.global_position)
	
	if equipped_weapon is RangedWeapon:
		# Tactical spacing for firearms
		if dist < ideal_combat_dist_min:
			# Too close: back up while facing target!
			var retreat_dir := -dir_to_target
			retreat_dir = _steer_avoid_obstacles(retreat_dir)
			velocity = retreat_dir * (run_speed * 0.7)
			facing_direction = dir_to_target
			# Can shoot while keeping distance
			_try_tactical_ranged_shot()
			return
		elif dist <= ideal_combat_dist_max:
			# Inside sweet spot: halt and engage
			velocity = Vector2.ZERO
			facing_direction = dir_to_target
			set_state(AIState.ATTACK)
			return
		else:
			# Advance towards sweet spot
			var move_dir := _steer_avoid_obstacles(dir_to_target)
			velocity = move_dir * run_speed
	else:
		# Melee: advance directly to melee range
		if dist <= attack_range:
			set_state(AIState.ATTACK)
			return
		var move_dir := _steer_avoid_obstacles(dir_to_target)
		velocity = move_dir * run_speed

func _process_attack_state(_delta: float) -> void:
	if not is_instance_valid(current_target):
		set_state(AIState.SEARCH)
		return
		
	var dist := global_position.distance_to(current_target.global_position)
	var dir_to_target := global_position.direction_to(current_target.global_position)
	facing_direction = dir_to_target
	
	if equipped_weapon is RangedWeapon:
		if dist > ideal_combat_dist_max or dist < ideal_combat_dist_min:
			set_state(AIState.CHASE)
			return
			
		velocity = Vector2.ZERO
		if attack_timer <= 0.0:
			_perform_attack(current_target)
			attack_timer = attack_cooldown
	else:
		if dist > attack_range * 1.3:
			set_state(AIState.CHASE)
			return
		velocity = Vector2.ZERO
		if attack_timer <= 0.0:
			_perform_attack(current_target)
			attack_timer = attack_cooldown

func _try_tactical_ranged_shot() -> void:
	if attack_timer <= 0.0 and is_instance_valid(current_target):
		_perform_attack(current_target)
		attack_timer = attack_cooldown

func _perform_attack(target: Node2D) -> void:
	var aim_target := target.global_position + Vector2(0, -4)
	var dir := (global_position + Vector2(0, -4)).direction_to(aim_target)
	
	if equipped_weapon is RangedWeapon:
		var ranged := equipped_weapon as RangedWeapon
		# Check ammo
		if ranged.get_round_count() <= 0:
			# Auto reload bandit gun
			var ammo_types := ranged.get_resource().ammo_type
			var ammo_id: int = ammo_types[0] if not ammo_types.is_empty() else 9
			var ammo := ItemCreator.create_item_from_id(ammo_id)
			if ammo is NumberItem:
				ammo.number = ranged.get_resource().mag_size
				ranged.reload(ammo as NumberItem)
			if is_instance_valid(ammo):
				ammo.queue_free()
			attack_timer = 2.0 # Reload delay
			return
			
		if CombatManager.instance:
			var res := CombatManager.instance.fire_ranged_weapon(self, ranged, dir)
			if not res.get("hit") and is_instance_valid(target):
				var dist := global_position.distance_to(target.global_position)
				if dist <= 100.0:
					var dmg := randf_range(12.0, 20.0)
					if target.has_method("take_damage"):
						target.take_damage(dmg, self)
		else:
			# Direct fallback
			ranged.round.number -= 1
			var dmg := randf_range(15.0, 25.0)
			if target.has_method("take_damage"):
				target.take_damage(dmg, self)
			EventBus.weapon_fired.emit(global_position, dir, 5.0, dmg)
			EventBus.noise_emitted.emit(global_position, 1000.0, "gunshot")
	else:
		# Melee attack
		var dmg := randf_range(12.0, 18.0)
		if target.has_method("take_damage"):
			target.take_damage(dmg, self)
		elif "health" in target:
			target.health -= dmg
		EventBus.melee_attacked.emit(global_position, dir, dmg)
		EventBus.noise_emitted.emit(global_position, 100.0, "melee")

func take_damage(amount: float, attacker: Node = null) -> void:
	super.take_damage(amount, attacker)
	
	# If critically injured (< 25 health), bandit panics and flees
	if health > 0.0 and health <= 25.0 and is_instance_valid(attacker) and attacker is Node2D:
		flee_threat = attacker as Node2D
		set_state(AIState.FLEE)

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
	var is_attacking := current_state == AIState.ATTACK or (current_state == AIState.CHASE and attack_timer > 0.0)
	
	if is_attacking and is_instance_valid(equipped_weapon):
		anim_timer = 0.0
		if equipped_weapon is RangedWeapon:
			# Row 7=Aim: Up=28, Down=29, Left=30, Right=31
			# current_dir_idx: 0=Down, 1=Up, 2=Right, 3=Left
			const BODY_AIM_FRAMES := [29, 28, 31, 30]
			sprite.frame = clampi(BODY_AIM_FRAMES[current_dir_idx], 0, max_frame)
			
			if weapon_sprite and weapon_sprite.visible:
				var w_max := (weapon_sprite.hframes * weapon_sprite.vframes) - 1
				if equipped_weapon is Pistol or w_max < 60:
					# Pistol / Short Weapon Aim: Down=17, Up=16, Right=19, Left=18
					const PISTOL_AIM := [17, 16, 19, 18]
					weapon_sprite.frame = clampi(PISTOL_AIM[current_dir_idx], 0, w_max)
				else:
					# Long Rifle Aim: Down=57, Up=56, Right=59, Left=58
					const RIFLE_AIM := [57, 56, 59, 58]
					weapon_sprite.frame = clampi(RIFLE_AIM[current_dir_idx], 0, w_max)
		else:
			# Melee Attack: Up=20..21, Down=22..23, Left=24..25, Right=26..27
			const MELEE_BODY_ATK := [22, 20, 26, 24]
			sprite.frame = clampi(MELEE_BODY_ATK[current_dir_idx], 0, max_frame)
			if weapon_sprite and weapon_sprite.visible:
				var w_max := (weapon_sprite.hframes * weapon_sprite.vframes) - 1
				# Melee weapon attack: Down=62, Up=60, Right=66, Left=64
				const MELEE_WEAPON_ATK := [62, 60, 66, 64]
				weapon_sprite.frame = clampi(MELEE_WEAPON_ATK[current_dir_idx], 0, w_max)
	elif is_moving:
		anim_timer += delta * anim_fps
		var frame := int(anim_timer) % 4
		# Row 1=Down(4..7), Row 2=Up(8..11), Row 3=Right(12..15), Row 4=Left(16..19)
		sprite.frame = clampi(((current_dir_idx + 1) * 4) + frame, 0, max_frame)
		
		if weapon_sprite and weapon_sprite.visible and is_instance_valid(equipped_weapon):
			var w_max := (weapon_sprite.hframes * weapon_sprite.vframes) - 1
			if equipped_weapon is Pistol or w_max < 60:
				# Short weapon run: Down 0..3, Up 4..7, Right 8..11, Left 12..15
				weapon_sprite.frame = clampi((current_dir_idx * 4) + frame, 0, w_max)
			elif equipped_weapon is MainWeapon:
				# Long Rifle run: Down 40..43, Up 44..47, Right 48..51, Left 52..55
				weapon_sprite.frame = clampi(40 + (current_dir_idx * 4) + frame, 0, w_max)
			else:
				# Melee run: Down 44..47, Up 48..51, Right 52..55, Left 56..59
				weapon_sprite.frame = clampi(44 + (current_dir_idx * 4) + frame, 0, w_max)
	else:
		anim_timer = 0.0
		if is_instance_valid(equipped_weapon) and equipped_weapon is RangedWeapon and max_frame >= 35:
			# Gun idle pose: Down=33, Up=32, Right=35, Left=34
			const BODY_GUN_IDLE := [33, 32, 35, 34]
			sprite.frame = clampi(BODY_GUN_IDLE[current_dir_idx], 0, max_frame)
		else:
			# Row 0=Idle Melee: Down=0, Up=1, Right=2, Left=3
			sprite.frame = clampi(current_dir_idx, 0, max_frame)
		
		if weapon_sprite and weapon_sprite.visible and is_instance_valid(equipped_weapon):
			var w_max := (weapon_sprite.hframes * weapon_sprite.vframes) - 1
			if equipped_weapon is Pistol or w_max < 60:
				# Pistol / short idle: Down=21, Up=20, Right=23, Left=22
				const PISTOL_IDLE := [21, 20, 23, 22]
				weapon_sprite.frame = clampi(PISTOL_IDLE[current_dir_idx], 0, w_max)
			elif equipped_weapon is MainWeapon:
				# Long Rifle idle: Down=61, Up=60, Right=63, Left=62
				const RIFLE_IDLE := [61, 60, 63, 62]
				weapon_sprite.frame = clampi(RIFLE_IDLE[current_dir_idx], 0, w_max)
			else:
				# Melee idle: Down=40, Up=41, Right=42, Left=43
				const MELEE_IDLE := [40, 41, 42, 43]
				weapon_sprite.frame = clampi(MELEE_IDLE[current_dir_idx], 0, w_max)

func _on_death() -> void:
	if weapon_sprite:
		weapon_sprite.visible = false
	if sprite:
		sprite.rotation = PI * 0.5
		sprite.modulate = Color(0.6, 0.6, 0.6, 0.8)
		
	# Drop equipped weapon and ammo/supplies
	if is_instance_valid(equipped_weapon):
		equipped_weapon.global_position = global_position
		get_parent().add_child(equipped_weapon)
		EventBus.item_dropped.emit({"id": weapon_item_id, "name": equipped_weapon.name}, global_position)
		equipped_weapon = null
		
	# Drop ammo or bandage
	var bonus_id := 23 if randf() > 0.5 else 4 # Bandage or 9mm
	var bonus_item := ItemCreator.create_item_from_id(bonus_id)
	if bonus_item:
		bonus_item.global_position = global_position + Vector2(randf_range(-10, 10), randf_range(-10, 10))
		get_parent().add_child(bonus_item)
