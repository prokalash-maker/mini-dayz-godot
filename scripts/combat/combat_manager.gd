extends Node

class_name CombatManager

## CombatManager: Central coordinator for ranged and melee combat.
## Handles weapon firing, spread calculation, ballistic raycasts, melee hitboxes,
## damage application, durability degradation, and sound/noise propagation.

static var instance: CombatManager

# Default combat constants (matching MiniDayZ balance)
const DEFAULT_GUNSHOT_NOISE_RADIUS := 1000.0
const DEFAULT_MELEE_NOISE_RADIUS := 100.0
const MELEE_RANGE := 48.0
const UNARMED_MIN_DAMAGE := 8
const UNARMED_MAX_DAMAGE := 14

func _enter_tree() -> void:
	instance = self

## Execute attack from an entity (player or NPC) based on currently equipped weapon
func perform_attack(attacker: CharacterBody2D, target_dir: Vector2) -> Dictionary:
	if not is_instance_valid(attacker):
		return {"success": false, "reason": "invalid_attacker"}
		
	var inventory: PlayerInventory = attacker.get_node_or_null("Inventory")
	var weapon: Item = null
	
	if inventory:
		var w_state: int = attacker.get("weapon_state") if "weapon_state" in attacker else -1
		match w_state:
			PlayerStateMachine.WeaponState.MAIN_WEAPON:
				weapon = inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON]
			PlayerStateMachine.WeaponState.PISTOL:
				weapon = inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL]
			PlayerStateMachine.WeaponState.MELEE_WEAPON:
				weapon = inventory.equipment_slots[PlayerInventory.EquipmentType.MELEE_WEAPON]
			_:
				# Fallback priority if no weapon_state property (e.g. basic NPCs)
				if is_instance_valid(inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON]):
					weapon = inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON]
				elif is_instance_valid(inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL]):
					weapon = inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL]
				elif is_instance_valid(inventory.equipment_slots[PlayerInventory.EquipmentType.MELEE_WEAPON]):
					weapon = inventory.equipment_slots[PlayerInventory.EquipmentType.MELEE_WEAPON]
	
	if weapon is RangedWeapon:
		return fire_ranged_weapon(attacker, weapon, target_dir)
	else:
		return perform_melee_attack(attacker, weapon, target_dir)

## Fire a ranged firearm with spread, raycast hit detection, durability wear, and noise
func fire_ranged_weapon(attacker: CharacterBody2D, weapon: RangedWeapon, target_dir: Vector2) -> Dictionary:
	if not is_instance_valid(weapon):
		return {"success": false, "reason": "no_weapon"}
		
	if weapon.get_round_count() <= 0:
		if has_node("/root/AudioManager"):
			AudioManager.play_empty_click(attacker.global_position)
		return {"success": false, "reason": "no_ammo"}
		
	var res: RangedWeaponResource = weapon.get_resource()
	if not res:
		return {"success": false, "reason": "no_resource"}
		
	# 1. Consume 1 round
	weapon.round.number -= 1
	if weapon.round.number <= 0:
		weapon.round = null
		
	# 2. Calculate spread
	var is_moving: bool = attacker.velocity.length() > 5.0 if "velocity" in attacker else false
	var spread_deg: float = float(res.basic_spread)
	if is_moving:
		spread_deg += float(res.run_penalty)
	var max_spread_deg: float = float(res.max_spread) if res.max_spread > 0 else 25.0
	spread_deg = clampf(spread_deg, float(res.min_spread), max_spread_deg)
	
	# Mini DayZ Aim Focus bonus
	var focus: float = float(attacker.get("aim_focus")) if attacker.get("aim_focus") != null else 0.0
	var is_green_laser: bool = focus >= 0.85
	if is_green_laser:
		spread_deg = float(res.min_spread)
	elif focus > 0.0:
		spread_deg = lerpf(spread_deg, float(res.min_spread), focus * 0.85)
	elif attacker.get("is_aiming") == true:
		var steady_time: float = float(attacker.get("aim_steady_time")) if attacker.get("aim_steady_time") != null else 0.8
		var steady_ratio: float = clampf(steady_time / 0.8, 0.0, 1.0)
		spread_deg = lerpf(spread_deg, float(res.min_spread), steady_ratio * 0.85)

	# Sharpshooter perk bonus
	if attacker.is_in_group("player") and has_node("/root/PerkManager") and PerkManager.has_perk("sharpshooter"):
		spread_deg *= 0.75

	# Weapon Scope attachment bonus
	if is_instance_valid(weapon.scope):
		spread_deg *= 0.60
	
	# Determine effective range by weapon archetype
	var w_name := res.item_name.to_lower()
	var max_range := 800.0
	if weapon is Pistol:
		max_range = 480.0
	elif "mosin" in w_name or "svd" in w_name or "repeater" in w_name or "sks" in w_name:
		max_range = 1200.0 # Long-range rifle
	elif "shotgun" in w_name or "izh" in w_name or "remington" in w_name:
		max_range = 380.0 # Shotgun
	else:
		max_range = 850.0 # Assault rifles
	
	# 3. Raycast physics check
	var space_state := attacker.get_world_2d().direct_space_state
	var ray_start := attacker.global_position + Vector2(0, -4)
	var excludes: Array[RID] = [attacker.get_rid()]
	for child in attacker.get_children():
		if child is CollisionObject2D:
			excludes.append(child.get_rid())
	
	var is_shotgun := ("shotgun" in w_name or "izh" in w_name or "remington" in w_name)
	if is_shotgun and is_instance_valid(weapon.attachment) and weapon.attachment.get_item_id() == 35:
		spread_deg *= 0.50 # Shotgun choke narrows spread
	var num_pellets := 5 if is_shotgun else 1
	var single_damage := randf_range(float(res.min_damage), float(res.max_damage))
	if attacker.is_in_group("player") and has_node("/root/PerkManager") and PerkManager.has_perk("sharpshooter"):
		single_damage *= 1.20
	if is_green_laser and randf() < 0.65:
		single_damage *= 1.55 # Mini DayZ green laser critical shot
	var pellet_damage := single_damage / float(num_pellets)
	var hit_target: Node2D = null
	var damage_dealt := 0.0
	
	for p in range(num_pellets):
		var spread_angle_rad := deg_to_rad(randf_range(-spread_deg, spread_deg))
		var shot_dir := target_dir.normalized().rotated(spread_angle_rad)
		var ray_end := ray_start + (shot_dir * max_range)
		
		var query := PhysicsRayQueryParameters2D.create(ray_start, ray_end)
		query.exclude = excludes
		query.collide_with_areas = false
		query.collide_with_bodies = true
		query.collision_mask = 1 | 2 | 4 # World (1) + Walls/Doors (2) + Entities/NPCs (4)
		
		var hit_result := space_state.intersect_ray(query)
		var impact_pos := ray_end
		
		if not hit_result.is_empty():
			impact_pos = hit_result.get("position", ray_end)
			var collider = hit_result.get("collider")
			var target_entity = _find_damageable_entity(collider) if is_instance_valid(collider) else null
			if target_entity and is_instance_valid(target_entity) and target_entity != attacker:
				hit_target = target_entity
				damage_dealt += pellet_damage
				_apply_damage(target_entity, pellet_damage, attacker)
				if not (target_entity is BaseAI):
					EventBus.entity_damaged.emit(target_entity, pellet_damage, attacker)
		
		_spawn_bullet_tracer(ray_start, impact_pos, hit_target != null)
	
	_spawn_muzzle_flash(ray_start, target_dir)
	if not is_shotgun:
		_spawn_casing_ejection(ray_start, target_dir)
	
	# 4. Durability wear
	if res.wear_per_use > 0:
		weapon.durability = maxf(0.0, weapon.durability - res.wear_per_use)
		
	# 5. Emit noise (1000px standard for firearms, 120px for silenced)
	var noise_radius := DEFAULT_GUNSHOT_NOISE_RADIUS
	if weapon.is_silenced():
		noise_radius = 120.0
	EventBus.noise_emitted.emit(attacker.global_position, noise_radius, "gunshot")
	EventBus.weapon_fired.emit(attacker.global_position, target_dir, spread_deg, damage_dealt)
	if has_node("/root/AudioManager"):
		if weapon.is_silenced():
			AudioManager.play_ui(AudioManager.SFX_RELOAD)
		else:
			AudioManager.play_weapon_fire(res.item_name, attacker.global_position)
	if attacker.is_in_group("player") and has_node("/root/PlatformManager"):
		PlatformManager.rumble(0, 0.12, 0.6, 0.4)
	
	return {
		"success": true,
		"hit": hit_target,
		"damage": damage_dealt,
		"rounds_left": weapon.get_round_count(),
		"durability": weapon.durability
	}

## Spawns high-speed fading tracer streak
func _spawn_bullet_tracer(from_pos: Vector2, to_pos: Vector2, is_hit: bool) -> void:
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	var line := Line2D.new()
	line.width = 1.5
	line.default_color = Color(1.0, 0.9, 0.4, 0.9) # Golden tracer
	line.add_point(from_pos)
	line.add_point(to_pos)
	line.z_index = 50
	tree.current_scene.add_child(line)
	
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.07)
	tween.tween_callback(line.queue_free)

func _spawn_muzzle_flash(pos: Vector2, dir: Vector2) -> void:
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	var flash := Polygon2D.new()
	flash.color = Color(1.0, 0.95, 0.6, 0.9)
	flash.polygon = PackedVector2Array([
		Vector2(0, -3), Vector2(12, 0), Vector2(0, 3), Vector2(-2, 0)
	])
	flash.rotation = dir.angle()
	flash.position = pos + dir.normalized() * 12.0
	flash.z_index = 60
	tree.current_scene.add_child(flash)
	var tw := flash.create_tween()
	tw.tween_property(flash, "scale", Vector2(1.4, 1.4), 0.04)
	tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.04)
	tw.tween_callback(flash.queue_free)

func _spawn_casing_ejection(pos: Vector2, dir: Vector2) -> void:
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	var casing := Polygon2D.new()
	casing.color = Color(0.9, 0.8, 0.2, 0.85)
	casing.polygon = PackedVector2Array([
		Vector2(-1, -0.6), Vector2(1, -0.6), Vector2(1, 0.6), Vector2(-1, 0.6)
	])
	casing.position = pos
	casing.z_index = 45
	tree.current_scene.add_child(casing)
	var eject_dir := dir.orthogonal() * (1.0 if randf() > 0.5 else -1.0) + Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
	var target_pos := pos + eject_dir * randf_range(12.0, 22.0)
	var tw := casing.create_tween()
	tw.tween_property(casing, "position", target_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(casing, "rotation", randf_range(-PI, PI), 0.16)
	tw.tween_property(casing, "modulate:a", 0.0, 0.3)
	tw.tween_callback(casing.queue_free)

## Perform a melee attack (armed or unarmed)
func perform_melee_attack(attacker: CharacterBody2D, weapon: Item, target_dir: Vector2) -> Dictionary:
	var min_dmg: float = UNARMED_MIN_DAMAGE
	var max_dmg: float = UNARMED_MAX_DAMAGE
	var wear: float = 0.0
	
	if is_instance_valid(weapon) and weapon.resource is WeaponResource:
		var w_res: WeaponResource = weapon.resource as WeaponResource
		min_dmg = float(w_res.min_damage)
		max_dmg = float(w_res.max_damage)
		wear = w_res.wear_per_use
		if "durability" in weapon and wear > 0:
			weapon.durability = maxf(0.0, weapon.durability - wear)

	# Puncher perk bonus for player melee strikes
	if attacker.is_in_group("player") and has_node("/root/PerkManager") and PerkManager.has_perk("puncher"):
		min_dmg *= 1.30
		max_dmg *= 1.30
			
	var damage: float = randf_range(min_dmg, max_dmg)
	var attack_center := attacker.global_position + (target_dir.normalized() * (MELEE_RANGE * 0.5))
	
	var space_state := attacker.get_world_2d().direct_space_state
	var circle_shape := CircleShape2D.new()
	circle_shape.radius = MELEE_RANGE
	
	var shape_query := PhysicsShapeQueryParameters2D.new()
	shape_query.shape = circle_shape
	shape_query.transform = Transform2D(0.0, attack_center)
	shape_query.exclude = [attacker.get_rid()]
	shape_query.collision_mask = 1 | 2 | 4
	shape_query.collide_with_bodies = true
	shape_query.collide_with_areas = false
	
	var results := space_state.intersect_shape(shape_query, 8)
	var hit_count := 0
	var hit_entities: Array[Node] = []
	
	for res_dict in results:
		var collider = res_dict.get("collider")
		if collider and is_instance_valid(collider) and collider != attacker:
			var target_entity: Node = _find_damageable_entity(collider)
			if target_entity and is_instance_valid(target_entity) and target_entity != attacker and not hit_entities.has(target_entity):
				hit_entities.append(target_entity)
				_apply_damage(target_entity, damage, attacker)
				if not (target_entity is BaseAI):
					EventBus.entity_damaged.emit(target_entity, damage, attacker)
				hit_count += 1
			
	EventBus.melee_attacked.emit(attacker.global_position, target_dir, damage)
	EventBus.noise_emitted.emit(attacker.global_position, DEFAULT_MELEE_NOISE_RADIUS, "melee")
	if has_node("/root/AudioManager"):
		var is_cutting: bool = is_instance_valid(weapon) and (weapon is Knife or weapon is MeleeWeapon)
		AudioManager.play_melee_attack(attacker.global_position, is_cutting)
		if hit_count > 0:
			AudioManager.play_body_hit(attacker.global_position + target_dir.normalized() * 20.0)
	if attacker.is_in_group("player") and has_node("/root/PlatformManager"):
		PlatformManager.rumble(0, 0.08, 0.3, 0.2)
	
	return {
		"success": true,
		"damage": damage,
		"hit_count": hit_count
	}

## Attempt to reload the current ranged weapon from player inventory
func reload_equipped_weapon(inventory: PlayerInventory, slot_type: int) -> bool:
	if not is_instance_valid(inventory):
		return false
	if slot_type >= inventory.equipment_slots.size():
		return false
	var weapon: Item = inventory.equipment_slots[slot_type]
	if not (weapon is RangedWeapon):
		return false
		
	var ranged_w := weapon as RangedWeapon
	var res: RangedWeaponResource = ranged_w.get_resource()
	if not res or res.mag_size <= ranged_w.get_round_count():
		return false
		
	var total_reloaded := 0
	# Search all gear slots in inventory for matching ammo
	for gear_item in inventory.equipment_slots:
		if is_instance_valid(gear_item) and gear_item is Gear:
			for i in range(gear_item.slots.size()):
				var sub_item = gear_item.slots[i]
				if is_instance_valid(sub_item) and sub_item is NumberItem:
					if res.ammo_type.has(sub_item.get_item_id()) and sub_item.number > 0:
						var needed: int = res.mag_size - ranged_w.get_round_count()
						var take: int = mini(sub_item.number, needed)
						if take > 0:
							ranged_w.reload(sub_item)
							total_reloaded += take
							if sub_item.number <= 0:
								gear_item.slots[i] = null
								sub_item.queue_free()
						if ranged_w.get_round_count() >= res.mag_size:
							break
			if ranged_w.get_round_count() >= res.mag_size:
				break

	if total_reloaded > 0:
		inventory.update_inventory_ui()
		inventory.slot_item_changed.emit(slot_type, weapon)
		var p = inventory.owner if is_instance_valid(inventory.owner) else null
		if is_instance_valid(p) and p.has_method("update_weapon_hud"):
			p.update_weapon_hud()
		else:
			EventBus.weapon_ammo_changed.emit(str(weapon.get_item_name()), ranged_w.get_round_count(), res.mag_size)
		if has_node("/root/AudioManager"):
			var pos: Vector2 = inventory.global_position if "global_position" in inventory else Vector2.ZERO
			AudioManager.play_reload(ranged_w.get_item_name(), pos)
		return true
	return false

func _find_damageable_entity(node: Node) -> Node:
	var curr := node
	while curr and curr != get_tree().root:
		if curr.has_method("take_damage") or "health" in curr:
			return curr
		curr = curr.get_parent()
	return null

func _apply_damage(target: Node, damage: float, attacker: Node) -> void:
	if target.has_method("take_damage"):
		target.take_damage(damage, attacker)
	elif "health" in target:
		target.health -= damage
		if target.health <= 0:
			EventBus.entity_died.emit(target, target.global_position if "global_position" in target else Vector2.ZERO)
	elif target.has_node("Status"):
		var stat = target.get_node("Status")
		if "health" in stat:
			stat.health -= damage
			if stat.health <= 0:
				EventBus.entity_died.emit(target, target.global_position if "global_position" in target else Vector2.ZERO)
