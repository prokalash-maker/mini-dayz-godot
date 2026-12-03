extends Node2D

class_name AISpawner

## AISpawner: Coordinates active AI entities in proximity to the player.
## Enforces population limits, spawns appropriate AI per location type,
## and culls distant entities to guarantee 60 FPS performance (crucial for Nintendo Switch).

const ZombieScene := preload("res://scenes/ai/zombie.tscn")
const AnimalScene := preload("res://scenes/ai/animal.tscn")
const BanditScene := preload("res://scenes/ai/bandit.tscn")
const SurvivorScene := preload("res://scenes/ai/survivor.tscn")

const MAX_ACTIVE_ENTITIES := 25
const DESPAWN_RADIUS := 1400.0
const MIN_SPAWN_RADIUS := 350.0
const MAX_SPAWN_RADIUS := 700.0

var active_entities: Array[BaseAI] = []
var player_ref: Node2D = null
var spawn_timer: float = 0.0
var spawn_interval: float = 8.0
var _cull_timer: float = 1.0

func _ready() -> void:
	y_sort_enabled = true
	EventBus.player_spawned.connect(_on_player_spawned)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		player_ref = players[0] as Node2D

func _exit_tree() -> void:
	if EventBus.player_spawned.is_connected(_on_player_spawned):
		EventBus.player_spawned.disconnect(_on_player_spawned)

func _on_player_spawned(p: CharacterBody2D) -> void:
	player_ref = p

func _process(delta: float) -> void:
	if not is_instance_valid(player_ref):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			player_ref = players[0] as Node2D
		return
		
	_cull_timer -= delta
	if _cull_timer <= 0.0:
		_cull_timer = 1.0
		_prune_and_cull_entities()
	
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval
		_maintain_population()

func _prune_and_cull_entities() -> void:
	if not is_instance_valid(player_ref):
		return
	var player_pos := player_ref.global_position
	var kept: Array[BaseAI] = []
	for entity in active_entities:
		if not is_instance_valid(entity) or entity.is_queued_for_deletion():
			continue
		if entity.current_state == BaseAI.AIState.DEAD:
			continue
		var dist := entity.global_position.distance_to(player_pos)
		if dist > DESPAWN_RADIUS:
			entity.queue_free()
			continue
		kept.append(entity)
	active_entities = kept

func _is_valid_spawn_pos(pos: Vector2) -> bool:
	var ground := get_parent().get_node_or_null("Ground") if get_parent() else null
	if is_instance_valid(ground) and ground.has_method("is_water_at"):
		if ground.is_water_at(pos):
			return false
	var world_2d := get_world_2d()
	if world_2d:
		var q := PhysicsPointQueryParameters2D.new()
		q.position = pos
		q.collision_mask = 1 | 2
		q.collide_with_areas = false
		q.collide_with_bodies = true
		if not world_2d.direct_space_state.intersect_point(q, 1).is_empty():
			return false
	return true

func _maintain_population() -> void:
	var alive_count: int = 0
	for e in active_entities:
		if is_instance_valid(e) and not e.is_queued_for_deletion() and e.current_state != BaseAI.AIState.DEAD:
			alive_count += 1
	if alive_count >= MAX_ACTIVE_ENTITIES or not is_instance_valid(player_ref):
		return
		
	# Pick validated random position around player (avoid water & walls)
	var spawn_pos: Vector2 = Vector2.ZERO
	var found_pos: bool = false
	for _attempt in range(5):
		var angle := randf_range(0.0, TAU)
		var dist := randf_range(MIN_SPAWN_RADIUS, MAX_SPAWN_RADIUS)
		var cand: Vector2 = player_ref.global_position + (Vector2(cos(angle), sin(angle)) * dist)
		if _is_valid_spawn_pos(cand):
			spawn_pos = cand
			found_pos = true
			break
	if not found_pos:
		return
	
	# Spawn weighted mix: 55% Zombie, 20% Animal, 15% Bandit, 10% Survivor
	var roll := randf()
	if roll < 0.55:
		var z_types := [ZombieAI.ZombieType.NORMAL, ZombieAI.ZombieType.NORMAL, ZombieAI.ZombieType.FAST, ZombieAI.ZombieType.TANK, ZombieAI.ZombieType.SCREAMER]
		spawn_zombie(spawn_pos, z_types.pick_random())
	elif roll < 0.75:
		var a_types := [AnimalAI.AnimalType.DEER, AnimalAI.AnimalType.WOLF, AnimalAI.AnimalType.RABBIT]
		spawn_animal(spawn_pos, a_types.pick_random())
	elif roll < 0.90:
		var b_weapons := [BanditAI.BanditWeaponType.PISTOL, BanditAI.BanditWeaponType.SHOTGUN, BanditAI.BanditWeaponType.RIFLE, BanditAI.BanditWeaponType.MELEE]
		spawn_bandit(spawn_pos, b_weapons.pick_random())
	else:
		spawn_survivor(spawn_pos)

func spawn_zombie(pos: Vector2, z_type: int = 0) -> ZombieAI:
	var zombie := ZombieScene.instantiate() as ZombieAI
	zombie.zombie_type = z_type as ZombieAI.ZombieType
	zombie.skin_variant = randi_range(1, 8)
	zombie.global_position = pos
	add_child(zombie)
	active_entities.append(zombie)
	return zombie

func spawn_animal(pos: Vector2, a_type: int = 0) -> AnimalAI:
	var animal := AnimalScene.instantiate() as AnimalAI
	animal.animal_type = a_type as AnimalAI.AnimalType
	animal.global_position = pos
	add_child(animal)
	active_entities.append(animal)
	return animal

func spawn_bandit(pos: Vector2, b_weapon: int = 0) -> BanditAI:
	var bandit := BanditScene.instantiate() as BanditAI
	bandit.weapon_type = b_weapon as BanditAI.BanditWeaponType
	bandit.global_position = pos
	add_child(bandit)
	active_entities.append(bandit)
	return bandit

func spawn_survivor(pos: Vector2) -> SurvivorAI:
	var survivor := SurvivorScene.instantiate() as SurvivorAI
	survivor.global_position = pos
	add_child(survivor)
	active_entities.append(survivor)
	return survivor
