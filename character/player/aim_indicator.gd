extends Node2D

class_name AimIndicator

## AimIndicator: Authentic Mini DayZ dynamic aiming system.
## Automatically active whenever a firearm is held.
## Dynamically focuses stationary aim from Red (0-40%) -> Yellow (40-85%) -> Bright Green Laser (85-100%).
## Soft-locks onto hostiles in line-of-sight and boosts critical lethality when fully locked.

@export var player: CharacterBody2D

var is_active: bool = false
var aim_direction: Vector2 = Vector2.DOWN
var aim_distance: float = 400.0
var current_spread_deg: float = 5.0
var target_pos: Vector2 = Vector2.ZERO
var locked_enemy: Node2D = null
var _ray_query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.new()

func _ready() -> void:
	z_index = 25
	top_level = true # Render in global coordinates
	_ray_query.collide_with_areas = false
	_ray_query.collide_with_bodies = true
	_ray_query.collision_mask = 1 | 2 | 4 # World (1) + Walls/Doors (2) + Entities (4)

func setup(p: CharacterBody2D) -> void:
	player = p

func _process(_delta: float) -> void:
	if not is_instance_valid(player) or player.is_dead or player.is_in_car or not player.is_aiming:
		if is_active:
			is_active = false
			locked_enemy = null
			if is_instance_valid(player):
				player.aim_target_enemy = null
			queue_redraw()
		return

	var inventory: PlayerInventory = player.get_node_or_null("Inventory")
	if not inventory:
		is_active = false
		queue_redraw()
		return

	# Determine current equipped weapon
	var weapon: Item = null
	var w_state: int = player.weapon_state if "weapon_state" in player else -1
	if w_state == PlayerStateMachine.WeaponState.MAIN_WEAPON:
		weapon = inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON]
	elif w_state == PlayerStateMachine.WeaponState.PISTOL:
		weapon = inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL]

	if not (weapon is RangedWeapon) or player.is_reloading or not player.is_aiming:
		if is_active:
			is_active = false
			locked_enemy = null
			player.aim_target_enemy = null
			queue_redraw()
		return

	is_active = true
	global_position = player.global_position

	# Calculate range based on weapon archetype
	var res: RangedWeaponResource = (weapon as RangedWeapon).get_resource()
	var max_range: float = 480.0
	if res:
		var ammo_types := res.ammo_type
		var first_ammo: int = ammo_types[0] if not ammo_types.is_empty() else -1
		if first_ammo in [2, 3]: # 7.62 / 7.62x39 (Mosin, SVD, SKS)
			max_range = 1150.0
		elif first_ammo in [0, 1]: # 5.45 / 5.56 (AK, M4)
			max_range = 820.0
		elif first_ammo == 7: # 12cal shotgun
			max_range = 380.0
		elif first_ammo in [8, 10]: # .22lr / .357
			max_range = 620.0
		else:
			max_range = 480.0 # Pistols

	aim_distance = max_range
	var raw_dir: Vector2 = player.direction_to_mouse() if player.has_method("direction_to_mouse") else Vector2.DOWN
	if raw_dir.length_squared() < 0.01:
		raw_dir = player.last_direction

	# Soft Enemy Lock-on: target hostile inside cone (~20 degrees)
	locked_enemy = _find_best_target(raw_dir, aim_distance)
	player.aim_target_enemy = locked_enemy

	if is_instance_valid(locked_enemy):
		aim_direction = (locked_enemy.global_position - player.global_position).normalized()
	else:
		aim_direction = raw_dir

	# Spread calculation based on aim_focus
	var focus: float = player.aim_focus if "aim_focus" in player else 0.0
	var base_spread: float = float(res.basic_spread) if res else 6.0
	var min_spread: float = float(res.min_spread) if res else 2.0
	var run_pen: float = float(res.run_penalty) if res else 4.0
	var is_moving: bool = player.velocity.length() > 10.0

	if focus >= 0.85:
		current_spread_deg = min_spread
	else:
		var move_pen := run_pen if is_moving else 0.0
		current_spread_deg = lerpf(base_spread + move_pen, min_spread, focus * 0.85)

	# Raycast obstacle detection to stop laser at solid world geometry
	var space_state := get_world_2d().direct_space_state
	_ray_query.from = player.global_position
	_ray_query.to = player.global_position + (aim_direction * aim_distance)
	var excludes: Array[RID] = [player.get_rid()]
	for child in player.get_children():
		if child is CollisionObject2D:
			excludes.append(child.get_rid())
	_ray_query.exclude = excludes
	var hit := space_state.intersect_ray(_ray_query)
	if not hit.is_empty():
		aim_distance = player.global_position.distance_to(hit.position)

	target_pos = aim_direction * aim_distance
	queue_redraw()

func _find_best_target(dir: Vector2, max_dist: float) -> Node2D:
	var candidates: Array[Node] = get_tree().get_nodes_in_group("ai")
	
	var best_node: Node2D = null
	var best_angle := deg_to_rad(22.0)
	var p_pos := player.global_position

	for node in candidates:
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		if node.get("is_dead") == true:
			continue
		var fac: String = str(node.get("faction")) if "faction" in node else ""
		if fac != "zombie" and fac != "bandit" and fac != "predator":
			continue
		var to_tgt: Vector2 = node.global_position - p_pos
		var dist := to_tgt.length()
		if dist < 20.0 or dist > max_dist:
			continue
		var angle := absf(dir.angle_to(to_tgt))
		if angle < best_angle:
			best_angle = angle
			best_node = node
	return best_node

func _draw() -> void:
	if not is_active or not is_instance_valid(player) or not player.is_aiming:
		return

	var start_pt := Vector2.ZERO # Local origin is player.global_position
	var end_pt := target_pos
	var focus: float = player.aim_focus if is_instance_valid(player) and "aim_focus" in player else 0.0

	var line_color: Color
	var cone_color: Color
	var reticle_color: Color
	var line_width: float = 1.2

	# Authentic Mini DayZ 3-stage aim line: Red -> Yellow -> Bright Green
	if focus < 0.40:
		# Unfocused / Rapid Fire / Moving: RED
		line_color = Color(0.95, 0.20, 0.20, 0.65)
		cone_color = Color(0.95, 0.20, 0.20, 0.22)
		reticle_color = Color(0.95, 0.20, 0.20, 0.85)
		line_width = 1.2
	elif focus < 0.85:
		# Settling Aim: AMBER / YELLOW
		line_color = Color(1.0, 0.82, 0.18, 0.80)
		cone_color = Color(1.0, 0.82, 0.18, 0.18)
		reticle_color = Color(1.0, 0.82, 0.18, 0.90)
		line_width = 1.6
	else:
		# Full Lock / Lethal Precision: BRIGHT GREEN LASER
		line_color = Color(0.20, 1.0, 0.35, 0.95)
		cone_color = Color(0.20, 1.0, 0.35, 0.10)
		reticle_color = Color(0.20, 1.0, 0.35, 1.0)
		line_width = 2.0

	# 1. Main aim line
	draw_line(start_pt, end_pt, line_color, line_width, true)

	# 2. Dynamic spread cone lines (fades away as aim locks in)
	if focus < 0.85:
		var spread_rad := deg_to_rad(current_spread_deg * 0.5)
		var left_dir := aim_direction.rotated(-spread_rad)
		var right_dir := aim_direction.rotated(spread_rad)
		var cone_dist := minf(aim_distance, 200.0)
		draw_line(start_pt, left_dir * cone_dist, cone_color, 1.0, false)
		draw_line(start_pt, right_dir * cone_dist, cone_color, 1.0, false)

	# 3. Reticle and Locked Target Indicator
	if is_instance_valid(locked_enemy):
		# Target locked brackets [ + ]
		var t_pos := to_local(locked_enemy.global_position)
		var b_size := 12.0
		draw_rect(Rect2(t_pos - Vector2(b_size, b_size), Vector2(b_size * 2, b_size * 2)), reticle_color, false, 1.5)
		draw_line(t_pos + Vector2(-6, 0), t_pos + Vector2(6, 0), reticle_color, 1.5)
		draw_line(t_pos + Vector2(0, -6), t_pos + Vector2(0, 6), reticle_color, 1.5)
	else:
		# Circular Reticle at end point
		var reticle_radius := 4.5 if focus < 0.85 else 3.5
		draw_arc(end_pt, reticle_radius, 0.0, TAU, 16, reticle_color, 1.5, true)
		draw_line(end_pt + Vector2(-6, 0), end_pt + Vector2(-2, 0), reticle_color, 1.2)
		draw_line(end_pt + Vector2(2, 0), end_pt + Vector2(6, 0), reticle_color, 1.2)
		draw_line(end_pt + Vector2(0, -6), end_pt + Vector2(0, -2), reticle_color, 1.2)
		draw_line(end_pt + Vector2(0, 2), end_pt + Vector2(0, 6), reticle_color, 1.2)
