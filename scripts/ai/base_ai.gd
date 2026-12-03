extends CharacterBody2D

class_name BaseAI

## BaseAI: Base class for all non-player entities in Mini DayZ (Zombies, Animals, Bandits).
## Provides finite state machine, steering behaviors, vision cone & hearing perception,
## obstacle avoidance, health/damage management, and decoupled EventBus integration.

enum AIState {
	IDLE,
	WANDER,
	CHASE,
	ATTACK,
	FLEE,
	SEARCH,
	DEAD
}

signal state_changed(old_state: AIState, new_state: AIState)
signal died(entity: Node2D)

@export var entity_name: String = "Entity"
@export var faction: String = "hostile" # "zombie", "prey", "predator", "bandit"
@export var max_health: float = 40.0
@export var walk_speed: float = 40.0
@export var run_speed: float = 75.0
@export var vision_range: float = 280.0
@export var vision_angle_deg: float = 180.0
@export var hearing_range: float = 800.0

@export var attack_range: float = 32.0
@export var attack_damage_min: float = 10.0
@export var attack_damage_max: float = 16.0
@export var attack_cooldown: float = 1.2

var health: float = 40.0
var current_state: AIState = AIState.IDLE
var current_target: Node2D = null
var target_last_known_pos: Vector2 = Vector2.ZERO

var facing_direction: Vector2 = Vector2.DOWN
var wander_dest: Vector2 = Vector2.ZERO
var wander_timer: float = 0.0
var wander_interval: float = 3.5

var search_timer: float = 0.0
var search_duration: float = 5.0

var attack_timer: float = 0.0
var flee_threat: Node2D = null
var stun_timer: float = 0.0
var external_slow_multiplier: float = 1.0
var _perception_timer: float = 0.0
var _los_query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.new()
var _steer_query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.new()

# Obstacle avoidance ray distance
const AVOIDANCE_RAY_DIST := 24.0

func _ready() -> void:
	y_sort_enabled = true
	health = max_health
	add_to_group("ai")
	add_to_group(faction)
	
	_los_query.collide_with_areas = false
	_los_query.collide_with_bodies = true
	_los_query.collision_mask = 1 | 2 | 4
	_steer_query.collide_with_areas = false
	_steer_query.collide_with_bodies = true
	_steer_query.collision_mask = 1 | 2 | 4
	_perception_timer = 0.0
	
	EventBus.noise_emitted.connect(_on_noise_emitted)
	wander_timer = randf_range(1.0, wander_interval)

func _exit_tree() -> void:
	if EventBus.noise_emitted.is_connected(_on_noise_emitted):
		EventBus.noise_emitted.disconnect(_on_noise_emitted)

func apply_stun(duration: float) -> void:
	stun_timer = maxf(stun_timer, duration)

func _physics_process(delta: float) -> void:
	if current_state == AIState.DEAD:
		velocity = Vector2.ZERO
		return
		
	# Decrement cooldown timers
	if attack_timer > 0.0:
		attack_timer -= delta
	if wander_timer > 0.0:
		wander_timer -= delta
	if search_timer > 0.0:
		search_timer -= delta
	if stun_timer > 0.0:
		stun_timer -= delta
		velocity = Vector2.ZERO
		move_and_slide()
		return
		
	# Throttled perception scan (~12Hz for Switch ARM64 performance)
	_perception_timer -= delta
	if _perception_timer <= 0.0:
		_perception_timer = 0.08
		_scan_perception()
	
	# State execution
	match current_state:
		AIState.IDLE:
			_process_idle(delta)
		AIState.WANDER:
			_process_wander(delta)
		AIState.CHASE:
			_process_chase(delta)
		AIState.ATTACK:
			_process_attack_state(delta)
		AIState.FLEE:
			_process_flee(delta)
		AIState.SEARCH:
			_process_search(delta)
			
	if external_slow_multiplier < 1.0:
		velocity *= external_slow_multiplier
			
	# Update orientation
	if velocity.length() > 2.0:
		facing_direction = velocity.normalized()
		_update_sprite_direction(facing_direction)
		
	move_and_slide()
	
	# If blocked by a barricade or barricaded door during pursuit, attack it
	if current_state == AIState.CHASE or current_state == AIState.SEARCH:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			var collider := col.get_collider()
			if is_instance_valid(collider):
				var target_barr: Node = null
				if collider.is_in_group("barricades"):
					target_barr = collider
				elif collider.get_parent() and collider.get_parent().is_in_group("barricades"):
					target_barr = collider.get_parent()
					
				if is_instance_valid(target_barr) and target_barr.has_method("take_damage"):
					if attack_timer <= 0.0:
						_perform_attack(target_barr)
						attack_timer = attack_cooldown
					break

## State transitions
func set_state(new_state: AIState) -> void:
	if current_state == new_state or current_state == AIState.DEAD:
		return
	var old_state := current_state
	current_state = new_state
	state_changed.emit(old_state, new_state)
	
	match new_state:
		AIState.IDLE:
			velocity = Vector2.ZERO
		AIState.WANDER:
			_pick_new_wander_dest()
		AIState.SEARCH:
			search_timer = search_duration
		AIState.DEAD:
			_handle_death()

## Perception: scan for potential targets in vision cone
func _scan_perception() -> void:
	if current_state == AIState.DEAD or current_state == AIState.FLEE:
		return
		
	# If already have a valid target in chase or attack, check line of sight and range
	if is_instance_valid(current_target) and not current_target.is_queued_for_deletion():
		var dist := global_position.distance_to(current_target.global_position)
		if dist > vision_range * 1.5:
			# Lost target due to distance
			target_last_known_pos = current_target.global_position
			current_target = null
			set_state(AIState.SEARCH)
			return
		elif not _has_line_of_sight(current_target.global_position, current_target):
			# Lost line of sight behind wall
			target_last_known_pos = current_target.global_position
			current_target = null
			set_state(AIState.SEARCH)
			return
		else:
			target_last_known_pos = current_target.global_position
			return
	elif current_target != null:
		current_target = null
		set_state(AIState.IDLE)
			
	# Look for hostile entities (default: player)
	var potential_targets := get_tree().get_nodes_in_group("player")
	for node in potential_targets:
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not (node is Node2D):
			continue
		var eff_vision := vision_range
		var eff_proximity := 64.0
		if node.is_in_group("player"):
			if node.get("is_aiming") == true:
				eff_vision *= 0.60 # Project Zomboid stealth sneak: cuts detection range by 40%
				eff_proximity = 36.0
			elif node.get("is_sprinting") == true:
				eff_vision *= 1.25 # Sprinting draws attention from farther away
				eff_proximity = 80.0
			if has_node("/root/PerkManager") and PerkManager.has_perk("scout"):
				eff_vision *= 0.75 # Scout perk stealth bonus
				
		var dist := global_position.distance_to(node.global_position)
		if dist <= eff_vision:
			# Check vision angle
			var dir_to_target := global_position.direction_to(node.global_position)
			var angle_diff := rad_to_deg(absf(facing_direction.angle_to(dir_to_target)))
			# Either within cone or close proximity
			if angle_diff <= (vision_angle_deg * 0.5) or dist < eff_proximity:
				if _has_line_of_sight(node.global_position, node):
					_on_target_detected(node)
					return

## Raycast Line of Sight
func _has_line_of_sight(target_pos: Vector2, target_node: Node2D = null) -> bool:
	var space_state := get_world_2d().direct_space_state
	_los_query.from = global_position
	_los_query.to = target_pos
	var excludes: Array[RID] = [get_rid()]
	if is_instance_valid(target_node) and target_node is CollisionObject2D:
		excludes.append((target_node as CollisionObject2D).get_rid())
	_los_query.exclude = excludes
	var hit := space_state.intersect_ray(_los_query)
	if hit.is_empty():
		return true
	var collider = hit.get("collider")
	if collider and is_instance_valid(collider):
		# If collider is in player, prey, ai or target group, line of sight is clear
		if collider == target_node or collider.is_in_group("player") or collider.is_in_group("prey") or collider.is_in_group("ai") or collider == current_target:
			return true
	return false

## Hearing noise event dispatched globally
func _on_noise_emitted(origin: Vector2, radius: float, noise_type: String) -> void:
	if current_state == AIState.DEAD:
		return
	var dist := global_position.distance_to(origin)
	var effective_radius := minf(radius, hearing_range)
	if dist <= effective_radius:
		# If idle, wander, or searching, investigate the noise
		if current_state == AIState.IDLE or current_state == AIState.WANDER or current_state == AIState.SEARCH:
			target_last_known_pos = origin
			set_state(AIState.SEARCH)

## State handlers
func _process_idle(_delta: float) -> void:
	velocity = Vector2.ZERO
	if wander_timer <= 0.0:
		set_state(AIState.WANDER)

func _process_wander(delta: float) -> void:
	var dist := global_position.distance_to(wander_dest)
	if dist < 16.0 or wander_timer <= 0.0:
		velocity = Vector2.ZERO
		wander_timer = randf_range(2.0, wander_interval)
		set_state(AIState.IDLE)
		return
		
	var move_dir := global_position.direction_to(wander_dest)
	move_dir = _steer_avoid_obstacles(move_dir)
	velocity = move_dir * walk_speed

func _process_chase(_delta: float) -> void:
	if not is_instance_valid(current_target):
		set_state(AIState.SEARCH)
		return
		
	var dist := global_position.distance_to(current_target.global_position)
	if dist <= attack_range:
		set_state(AIState.ATTACK)
		return
		
	var move_dir := global_position.direction_to(current_target.global_position)
	move_dir = _steer_avoid_obstacles(move_dir)
	velocity = move_dir * run_speed

func _process_attack_state(_delta: float) -> void:
	if not is_instance_valid(current_target):
		set_state(AIState.SEARCH)
		return
		
	var dist := global_position.distance_to(current_target.global_position)
	if dist > attack_range * 1.3:
		set_state(AIState.CHASE)
		return
		
	velocity = Vector2.ZERO
	facing_direction = global_position.direction_to(current_target.global_position)
	
	if attack_timer <= 0.0:
		_perform_attack(current_target)
		attack_timer = attack_cooldown

func _process_flee(_delta: float) -> void:
	var threat_pos: Vector2
	if is_instance_valid(flee_threat):
		threat_pos = flee_threat.global_position
	elif target_last_known_pos != Vector2.ZERO:
		threat_pos = target_last_known_pos
	else:
		set_state(AIState.IDLE)
		return
		
	var dist := global_position.distance_to(threat_pos)
	if dist > 450.0:
		# Escaped danger
		flee_threat = null
		set_state(AIState.IDLE)
		return
		
	var flee_dir := threat_pos.direction_to(global_position)
	flee_dir = _steer_avoid_obstacles(flee_dir)
	velocity = flee_dir * run_speed

func _process_search(_delta: float) -> void:
	if search_timer <= 0.0 or target_last_known_pos == Vector2.ZERO:
		set_state(AIState.IDLE)
		return
		
	var dist := global_position.distance_to(target_last_known_pos)
	if dist < 20.0:
		# Reached investigated point, look around then return to idle
		velocity = Vector2.ZERO
		return
		
	var move_dir := global_position.direction_to(target_last_known_pos)
	move_dir = _steer_avoid_obstacles(move_dir)
	velocity = move_dir * walk_speed

## Obstacle avoidance using whiskers
func _steer_avoid_obstacles(desired_dir: Vector2) -> Vector2:
	if desired_dir == Vector2.ZERO:
		return Vector2.ZERO
		
	var space_state := get_world_2d().direct_space_state
	var angles: Array[float] = [0.0, 35.0, -35.0, 70.0, -70.0]
	_steer_query.from = global_position
	_steer_query.exclude = [get_rid()]
	
	for angle in angles:
		var check_dir := desired_dir.rotated(deg_to_rad(angle))
		_steer_query.to = global_position + (check_dir * AVOIDANCE_RAY_DIST)
		var hit := space_state.intersect_ray(_steer_query)
		if hit.is_empty():
			return check_dir
			
	return desired_dir

func _pick_new_wander_dest() -> void:
	var angle := randf_range(0.0, TAU)
	var dist := randf_range(40.0, 120.0)
	wander_dest = global_position + Vector2(cos(angle), sin(angle)) * dist
	wander_timer = randf_range(2.0, wander_interval)

## Target spotted hook
func _on_target_detected(target: Node2D) -> void:
	current_target = target
	target_last_known_pos = target.global_position
	set_state(AIState.CHASE)

## Take damage hook
func take_damage(amount: float, attacker: Node = null) -> void:
	if current_state == AIState.DEAD:
		return
		
	health = maxf(0.0, health - amount)
	EventBus.entity_damaged.emit(self, amount, attacker)
	
	if health <= 0.0:
		set_state(AIState.DEAD)
	else:
		# React to attacker
		_perception_timer = 0.0
		if is_instance_valid(attacker) and attacker is Node2D:
			if faction == "prey":
				flee_threat = attacker as Node2D
				set_state(AIState.FLEE)
			elif faction == "predator" and health <= (max_health * 0.3):
				flee_threat = attacker as Node2D
				current_target = null
				set_state(AIState.FLEE)
			elif current_state != AIState.CHASE and current_state != AIState.ATTACK:
				current_target = attacker as Node2D
				target_last_known_pos = (attacker as Node2D).global_position
				set_state(AIState.CHASE)

func _handle_death() -> void:
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	remove_from_group("ai")
	remove_from_group(faction)
	died.emit(self)
	EventBus.entity_died.emit(self, global_position)
	if has_node("/root/PerkManager"):
		var pts := 20
		if faction == "zombie":
			pts = 25
		elif faction == "bandit":
			pts = 50
		PerkManager.add_score(pts)
	_on_death()
	if is_inside_tree():
		get_tree().create_timer(20.0).timeout.connect(func() -> void:
			if is_instance_valid(self) and not is_queued_for_deletion():
				queue_free()
		)

## Virtual methods
func _perform_attack(_target: Node2D) -> void:
	pass

func _update_sprite_direction(_dir: Vector2) -> void:
	pass

func _on_death() -> void:
	pass
