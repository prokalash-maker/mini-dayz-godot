extends CharacterBody2D

class_name Player

var status := PlayerStatus
@onready var inventory := $Inventory as PlayerInventory
@onready var state_machine := $StateMachine as PlayerStateMachine
@onready var animation_tree := $AnimationTree as AnimationTree
@onready var playback := animation_tree.get('parameters/playback') as AnimationNodeStateMachinePlayback
@onready var detection_area := $DetectionArea

var last_direction := Vector2.DOWN
var direction: Vector2 = Vector2.ZERO
var target_position: Vector2 = Vector2.ZERO
var weapon_state := PlayerStateMachine.WeaponState.MELEE_WEAPON
var camera: Camera2D
var aim_indicator: Node2D
const AimIndicatorScript := preload("res://character/player/aim_indicator.gd")
const BloodDropTexture0 := preload("res://asset/images/effect/blood_drop-sheet0.png")
const BloodDropTexture1 := preload("res://asset/images/effect/blood_drop-sheet1.png")

# Building Occlusion & Silhouette
var silhouette: Sprite2D = null
var occluding_buildings: Dictionary = {}
var _force_behind_building: bool = false

# Sprint & Aim modifiers
const SPRINT_MULTIPLIER := 1.38
const AIM_WALK_MULTIPLIER := 0.45
var is_sprinting := false
var is_aiming := false
var is_in_car := false
var aim_focus: float = 0.0
var aim_target_enemy: Node2D = null
var _bleed_timer: float = 0.0

var warmth_bonus: float:
	get:
		var total_heat: float = 0.0
		if not is_instance_valid(inventory):
			return 0.0
		for slot in [PlayerInventory.EquipmentType.HELMET, PlayerInventory.EquipmentType.CLOTHES, PlayerInventory.EquipmentType.PANTS, PlayerInventory.EquipmentType.VEST]:
			var gear = inventory.equipment_slots[slot]
			if is_instance_valid(gear) and gear is Gear:
				var res = gear.resource as GearResource
				if res:
					total_heat += res.heat * 12.0
		return total_heat

var is_sheltered: bool = false:
	set(val):
		is_sheltered = val
		_update_silhouette_visibility()
var is_dead: bool = false:
	set(val):
		is_dead = val
		_update_silhouette_visibility()
var _footstep_timer: float = 0.0

# Shooting, Timed Reloading & Durability Jamming
var _attack_timer: float = 0.0
var is_reloading: bool = false
var reload_timer: float = 0.0
var reload_duration: float = 0.0
var is_jammed: bool:
	get:
		var cw := _get_active_weapon()
		return (cw as RangedWeapon).is_jammed if cw is RangedWeapon else false
	set(val):
		var cw := _get_active_weapon()
		if cw is RangedWeapon:
			(cw as RangedWeapon).is_jammed = val

var current_skin_path: String = ""
var last_hit_blocked: bool = false
var _sand_layer_ref: TileMapLayer = null
var _ground_layer_ref: TileMapLayer = null
var _layers_cached: bool = false

func _ready() -> void:
	add_to_group("player")
	
	# Setup Camera if not present
	_setup_camera()
	
	# Setup visual AimIndicator
	_setup_aim_indicator()
	
	# Setup building occlusion silhouette
	_setup_silhouette()
	
	# Setup headlamp illumination
	_setup_headlamp()
	
	# Initialize State Machine & Detection
	state_machine.set_state('Idle')
	inventory.equipment_changed.connect($Sprites.set_texture)
	inventory.equipment_changed.connect(_on_equipment_changed)
	detection_area.inventory = inventory
	_setup_starter_equipment()
	update_weapon_hud()
	
	# Connect status updates to EventBus
	if status:
		if status.health <= 0.0:
			status.reset()
		is_dead = false
		set_physics_process(true)
		var sprites = get_node_or_null("Sprites")
		if sprites:
			sprites.rotation_degrees = 0.0
			sprites.modulate = Color.WHITE
		status.status_changed.connect(_on_status_changed)
		status.bleeding_state_changed.connect(_on_bleeding_state_changed)
		status.sick_state_changed.connect(_on_sick_state_changed)
		if status.has_signal("cough_occurred"):
			status.cough_occurred.connect(_on_cough_occurred)
		status.died.connect(_on_player_died)
		_on_status_changed()
		
	# Register for saving
	SaveManager.register_provider("player", self)
	EventBus.player_spawned.emit(self)

func _exit_tree() -> void:
	if is_instance_valid(status):
		if status.status_changed.is_connected(_on_status_changed):
			status.status_changed.disconnect(_on_status_changed)
		if status.bleeding_state_changed.is_connected(_on_bleeding_state_changed):
			status.bleeding_state_changed.disconnect(_on_bleeding_state_changed)
		if status.sick_state_changed.is_connected(_on_sick_state_changed):
			status.sick_state_changed.disconnect(_on_sick_state_changed)
		if status.has_signal("cough_occurred") and status.cough_occurred.is_connected(_on_cough_occurred):
			status.cough_occurred.disconnect(_on_cough_occurred)
		if status.died.is_connected(_on_player_died):
			status.died.disconnect(_on_player_died)
	if has_node("/root/SaveManager"):
		SaveManager.unregister_provider("player")

func _on_bleeding_state_changed(b: bool) -> void:
	EventBus.player_bleeding_changed.emit(b)

func _on_sick_state_changed(s: bool) -> void:
	EventBus.player_sick_changed.emit(s)

func _setup_aim_indicator() -> void:
	aim_indicator = get_node_or_null("AimIndicator")
	if not aim_indicator:
		aim_indicator = Node2D.new()
		aim_indicator.set_script(AimIndicatorScript)
		aim_indicator.name = "AimIndicator"
		add_child(aim_indicator)
	if aim_indicator.has_method("setup"):
		aim_indicator.setup(self)

func _setup_silhouette() -> void:
	silhouette = get_node_or_null("Silhouette") as Sprite2D
	if not silhouette:
		silhouette = Sprite2D.new()
		silhouette.name = "Silhouette"
		silhouette.z_index = 2
		silhouette.z_as_relative = false
		silhouette.visible = false
		var sprites_node := get_node_or_null("Sprites") as Node2D
		var skin_node := get_node_or_null("Sprites/Skin") as Sprite2D
		if skin_node:
			silhouette.texture = skin_node.texture
			silhouette.hframes = skin_node.hframes
			silhouette.vframes = skin_node.vframes
			silhouette.offset = skin_node.offset
		if sprites_node:
			silhouette.position = sprites_node.position
			silhouette.scale = sprites_node.scale
			silhouette.rotation = sprites_node.rotation
		else:
			silhouette.position = Vector2(0, -14)
		
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/silhouette.gdshader")
		silhouette.material = mat
		add_child(silhouette)

func set_skin(skin_path: String) -> void:
	if not ResourceLoader.exists(skin_path):
		return
	var tex := load(skin_path) as Texture2D
	if not tex:
		return
	current_skin_path = skin_path
	var skin_node := get_node_or_null("Sprites/Skin") as Sprite2D
	if skin_node:
		skin_node.texture = tex
	if is_instance_valid(silhouette):
		silhouette.texture = tex

func set_building_occluded(building: Node, occluded: bool) -> void:
	if not is_instance_valid(building):
		return
	if occluded:
		occluding_buildings[building] = true
	else:
		occluding_buildings.erase(building)
	_update_silhouette_visibility()

func set_behind_building(behind: bool) -> void:
	_force_behind_building = behind
	_update_silhouette_visibility()

func _update_silhouette_visibility() -> void:
	if not is_instance_valid(silhouette):
		return
	var any_occluding := _force_behind_building
	if not any_occluding:
		for b in occluding_buildings.keys():
			if not is_instance_valid(b):
				occluding_buildings.erase(b)
			elif occluding_buildings[b]:
				any_occluding = true
				break
	silhouette.visible = (any_occluding and not is_sheltered and not is_dead)

var headlamp_light: PointLight2D = null

func _setup_headlamp() -> void:
	headlamp_light = get_node_or_null("HeadlampLight") as PointLight2D
	if not headlamp_light:
		headlamp_light = PointLight2D.new()
		headlamp_light.name = "HeadlampLight"
		headlamp_light.enabled = false
		headlamp_light.color = Color(1.0, 0.95, 0.8, 1.0)
		headlamp_light.energy = 1.15
		headlamp_light.texture_scale = 1.6
		var light_tex := preload("res://asset/images/effect/light_sprite-sheet0.png")
		headlamp_light.texture = light_tex
		headlamp_light.position = Vector2(0, -12)
		add_child(headlamp_light)

func has_nvg_equipped() -> bool:
	if not is_instance_valid(inventory):
		return false
	var helmet: Item = inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET]
	if is_instance_valid(helmet) and helmet.resource:
		return helmet.global_id == 132 or helmet.resource.item_name == "NVG"
	return false

func has_headlamp_equipped() -> bool:
	if not is_instance_valid(inventory):
		return false
	var helmet: Item = inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET]
	if is_instance_valid(helmet) and helmet.resource:
		return helmet.global_id == 129 or helmet.resource.item_name == "Headlamp"
	return false

func has_gasmask_equipped() -> bool:
	if not is_instance_valid(inventory):
		return false
	var helmet: Item = inventory.equipment_slots[PlayerInventory.EquipmentType.HELMET]
	if is_instance_valid(helmet) and helmet.resource:
		return helmet.global_id == 126 or helmet.resource.item_name == "Gasmask"
	return false

func _on_equipment_changed(type: int, item: Item) -> void:
	update_weapon_hud()
	if is_instance_valid(headlamp_light):
		headlamp_light.enabled = has_headlamp_equipped()
	if is_instance_valid(item):
		# Auto-equip newly picked up or equipped firearms
		if type == PlayerInventory.EquipmentType.MAIN_WEAPON:
			state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
		elif type == PlayerInventory.EquipmentType.PISTOL and weapon_state == PlayerStateMachine.WeaponState.MELEE_WEAPON:
			state_machine.switch_weapon(PlayerStateMachine.WeaponState.PISTOL, true)
	else:
		# Item unequipped or dropped: fall back gracefully
		if (type == PlayerInventory.EquipmentType.MAIN_WEAPON and weapon_state == PlayerStateMachine.WeaponState.MAIN_WEAPON) or \
		   (type == PlayerInventory.EquipmentType.PISTOL and weapon_state == PlayerStateMachine.WeaponState.PISTOL):
			if is_instance_valid(inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON]):
				state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
			elif is_instance_valid(inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL]):
				state_machine.switch_weapon(PlayerStateMachine.WeaponState.PISTOL, true)
			else:
				state_machine.switch_weapon(PlayerStateMachine.WeaponState.MELEE_WEAPON, true)

func _setup_camera() -> void:
	camera = get_node_or_null("Camera2D")
	if not camera:
		camera = Camera2D.new()
		camera.name = "Camera2D"
		add_child(camera)
	camera.zoom = Vector2(2.0, 2.0)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	var listener := camera.get_node_or_null("AudioListener2D") as AudioListener2D
	if not listener:
		listener = AudioListener2D.new()
		listener.name = "AudioListener2D"
		camera.add_child(listener)
	listener.make_current()

func _setup_starter_equipment() -> void:
	if not is_instance_valid(inventory):
		return
	# Equip starter T-shirt (id 111) if slot is empty
	if not is_instance_valid(inventory.equipment_slots[PlayerInventory.EquipmentType.CLOTHES]):
		var tshirt: Item = ItemCreator.create_item_from_id(111)
		if tshirt:
			inventory.equipment_slots[PlayerInventory.EquipmentType.CLOTHES] = tshirt
			$Sprites.set_texture(PlayerInventory.EquipmentType.CLOTHES, tshirt)
			inventory.slot_item_changed.emit(PlayerInventory.EquipmentType.CLOTHES, tshirt)
	# Equip starter Jeans (id 114) if slot is empty
	if not is_instance_valid(inventory.equipment_slots[PlayerInventory.EquipmentType.PANTS]):
		var jeans: Item = ItemCreator.create_item_from_id(114)
		if jeans:
			inventory.equipment_slots[PlayerInventory.EquipmentType.PANTS] = jeans
			$Sprites.set_texture(PlayerInventory.EquipmentType.PANTS, jeans)
			inventory.slot_item_changed.emit(PlayerInventory.EquipmentType.PANTS, jeans)

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return
	state_machine.run()
	
	# Attack timer cooldown
	_attack_timer = maxf(0.0, _attack_timer - delta)
	
	# Process timed reloading
	if is_reloading:
		is_sprinting = false  # Clamp to walk speed while reloading, matching Mini DayZ mechanics
		reload_timer -= delta
		var progress := clampf(1.0 - (reload_timer / maxf(0.01, reload_duration)), 0.0, 1.0)
		EventBus.player_reload_progress.emit(progress)
		if reload_timer <= 0.0:
			finish_reload()
				
	var current_w = _get_active_weapon()
	var has_firearm: bool = (current_w is RangedWeapon)
	is_aiming = has_firearm and Input.is_action_pressed("aim") and not is_reloading and not is_dead and not is_in_car

	# 1. Mini DayZ Aim Focus calculation (Red -> Yellow -> Green laser)
	if is_aiming:
		var res: RangedWeaponResource = current_w.get_resource()
		var is_moving: bool = velocity.length() > 10.0
		var aim_spd: float = float(res.aim_speed) if (res and res.aim_speed > 0.0) else 1.2

		if is_moving:
			aim_focus = maxf(0.0, aim_focus - 1.5 * delta)
		else:
			# High aim_speed in Mini DayZ = faster lock-on (aim_speed 3.0 gives ~1.0-1.2s to green lock)
			var base_rate: float = maxf(0.5, aim_spd * 0.45)
			if status and status.temperature < 25.0:
				base_rate *= 0.65 # Shivering penalty slows focus
			if has_node("/root/PerkManager") and PerkManager.has_perk("sharpshooter"):
				base_rate *= 1.25 # Perk bonus accelerates focus
			aim_focus = minf(1.0, aim_focus + base_rate * delta)

		# Turn towards aim direction when aiming
		var aim_d := direction_to_mouse()
		if is_instance_valid(aim_target_enemy):
			aim_d = (aim_target_enemy.global_position - global_position).normalized()
		if aim_d.length_squared() > 0.01:
			last_direction = aim_d
	else:
		aim_focus = 0.0
		aim_target_enemy = null

	# 2. Continuous fire while holding attack button
	if Input.is_action_pressed("attack") and not is_reloading and not is_dead and _attack_timer <= 0.0:
		if has_firearm:
			var shot_dir := direction_to_mouse()
			if is_aiming and is_instance_valid(aim_target_enemy):
				shot_dir = (aim_target_enemy.global_position - global_position).normalized()
			if shot_dir != Vector2.ZERO:
				last_direction = shot_dir
			attack(shot_dir)

	# Click-to-move fallback or mouse destination
	if direction == Vector2.ZERO and target_position != Vector2.ZERO:
		direction = position.direction_to(target_position)
	else:
		target_position = Vector2.ZERO

	# 3. Sprint & Stamina Mechanics
	var can_sprint: bool = status.stamina > 4.0 and not is_reloading and not is_aiming
	is_sprinting = Input.is_action_pressed("sprint") and can_sprint and direction != Vector2.ZERO
	if is_sprinting:
		var drain_rate: float = status.stamina_drain_rate
		if has_node("/root/PerkManager") and PerkManager.has_perk("sprinter"):
			drain_rate *= 0.75
		status.stamina = maxf(0.0, status.stamina - drain_rate * delta)
	else:
		var rec_rate := status.stamina_recovery_rate
		if direction == Vector2.ZERO:
			rec_rate *= 1.5 # Standing still recovers stamina faster
		if status.hunger <= 0.0:
			rec_rate *= 0.5
		if status.is_sick:
			rec_rate *= 0.7
		status.stamina = minf(status.max_stamina, status.stamina + rec_rate * delta)

	# 4. Bleeding Blood Drops Trail & Scent
	if status.is_bleeding:
		_bleed_timer -= delta
		if _bleed_timer <= 0.0:
			_bleed_timer = randf_range(0.7, 1.2)
			_spawn_blood_drop()
			# Project Zomboid scent mechanic: blood draws zombies within 320px
			EventBus.noise_emitted.emit(global_position, 320.0, "blood_scent")

	# 5. Speed computation
	var current_speed: float = float(status.speed)
	if has_node("/root/PerkManager") and PerkManager.has_perk("sprinter"):
		current_speed *= 1.15
	if is_aiming:
		current_speed *= AIM_WALK_MULTIPLIER # Slow precision walk
	elif is_sprinting:
		current_speed *= SPRINT_MULTIPLIER
	
	if direction != Vector2.ZERO:
		last_direction = direction
		velocity = velocity.move_toward(direction * current_speed, current_speed * 5.0 * delta)
		GameState.distance_traveled += velocity.length() * delta
		EventBus.player_moved.emit(global_position)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, current_speed * 4.0 * delta)
		
	move_and_slide()
	
	# Sync silhouette frame, flip, and transform with character animation
	if is_instance_valid(silhouette) and silhouette.visible:
		var skin = get_node_or_null("Sprites/Skin") as Sprite2D
		if skin:
			silhouette.frame = skin.frame
			silhouette.flip_h = skin.flip_h
		var sprites = get_node_or_null("Sprites") as Node2D
		if sprites:
			silhouette.position = sprites.position
			silhouette.scale = sprites.scale
			silhouette.rotation = sprites.rotation
	
	# Smooth Camera lead towards aim direction
	if is_instance_valid(camera):
		var target_offset := Vector2.ZERO
		if is_aiming:
			var aim_dir := direction_to_mouse()
			if is_instance_valid(aim_target_enemy):
				aim_dir = (aim_target_enemy.global_position - global_position).normalized()
			target_offset = aim_dir * (40.0 + aim_focus * 80.0)
		camera.offset = camera.offset.lerp(target_offset, 10.0 * delta)
	
	# Footstep audio
	if velocity.length() > 20.0:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.28 if is_sprinting else 0.42
			_play_footstep()
	else:
		_footstep_timer = 0.05

func get_current_surface() -> String:
	if not _layers_cached:
		var tree := get_tree()
		if tree and tree.current_scene:
			_sand_layer_ref = tree.current_scene.find_child("SandLayer", true, false) as TileMapLayer
			_ground_layer_ref = tree.current_scene.find_child("GroundLayer", true, false) as TileMapLayer
			_layers_cached = true
	if is_instance_valid(_sand_layer_ref):
		var tile_coord := _sand_layer_ref.local_to_map(_sand_layer_ref.to_local(global_position))
		if _sand_layer_ref.get_cell_source_id(tile_coord) != -1:
			return "sand"
	if is_instance_valid(_ground_layer_ref):
		var tile_coord := _ground_layer_ref.local_to_map(_ground_layer_ref.to_local(global_position))
		var tile_data := _ground_layer_ref.get_cell_tile_data(tile_coord)
		if tile_data and tile_data.terrain == 1:
			return "concrete"
	return "grass"

func _play_footstep() -> void:
	if has_node("/root/AudioManager"):
		var surface := get_current_surface()
		AudioManager.play_footstep(surface, global_position, is_sprinting)
		EventBus.noise_emitted.emit(global_position, 120.0 if not is_sprinting else 260.0, "footstep")

func _spawn_blood_drop() -> void:
	var b := Sprite2D.new()
	b.texture = BloodDropTexture0 if randf() < 0.5 else BloodDropTexture1
	b.global_position = global_position + Vector2(randf_range(-3, 3), randf_range(2, 6))
	b.z_index = 1
	var parent_node := get_parent()
	if parent_node:
		parent_node.add_child(b)
		var tween := b.create_tween()
		tween.tween_interval(12.0)
		tween.tween_property(b, "modulate:a", 0.0, 4.0)
		tween.tween_callback(b.queue_free)

func _on_cough_occurred() -> void:
	if has_node("/root/AudioManager"):
		var cough_sfx := load("res://asset/media/effect/body_1.ogg") as AudioStream
		if cough_sfx:
			AudioManager.play_ui(cough_sfx)
	EventBus.interaction_prompt_updated.emit("*COUGH!* Infection noise alerts nearby infected...")

func get_input_direction() -> void:
	direction = Input.get_vector('move_left', 'move_right', 'move_up', 'move_down')

func is_moving() -> bool:
	return velocity != Vector2.ZERO

func direction_to_mouse() -> Vector2:
	if has_node("/root/PlatformManager") and PlatformManager.is_using_controller():
		var r_stick := Vector2(
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		)
		if r_stick.length() > 0.25:
			last_direction = r_stick.normalized()
			return last_direction
	last_direction = position.direction_to(get_global_mouse_position())
	return last_direction

func get_inventory() -> Array:
	return $Inventory.equipment_slots

func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	if event.is_action_pressed("attack"):
		var cw := _get_active_weapon()
		if not (cw is RangedWeapon) and not is_reloading and _attack_timer <= 0.0:
			var aim_dir := direction_to_mouse()
			if aim_dir != Vector2.ZERO:
				last_direction = aim_dir
			attack(aim_dir)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reload"):
		start_reload()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E):
		# 1. Friendly Survivors
		var survivors := get_tree().get_nodes_in_group("survivors")
		for s in survivors:
			if is_instance_valid(s) and global_position.distance_to(s.global_position) < 65.0:
				var reply: String = s.interact(self)
				EventBus.interaction_prompt_updated.emit(reply)
				get_viewport().set_input_as_handled()
				return
		
		# 2. Airdrop crates
		var airdrops := get_tree().get_nodes_in_group("airdrops")
		for ad in airdrops:
			if is_instance_valid(ad) and global_position.distance_to(ad.global_position) < 70.0 and not ad.is_looted:
				ad.claim_airdrop(self)
				EventBus.interaction_prompt_updated.emit("Claimed Airdrop Supplies!")
				get_viewport().set_input_as_handled()
				return
				
		# 3. Heli-Crash military crate
		var helis := get_tree().get_nodes_in_group("heli_crashes")
		for h in helis:
			if is_instance_valid(h) and global_position.distance_to(h.global_position) < 85.0 and not h.is_looted:
				h.search_crate(self)
				EventBus.interaction_prompt_updated.emit("Searched Military Crate!")
				get_viewport().set_input_as_handled()
				return
				
		# 4. Garden crops harvest
		var gardens := get_tree().get_nodes_in_group("gardens")
		for g in gardens:
			if is_instance_valid(g) and global_position.distance_to(g.global_position) < 60.0 and g.is_ripe:
				g.harvest(self)
				EventBus.interaction_prompt_updated.emit("Harvested Fresh Crops!")
				get_viewport().set_input_as_handled()
				return
				
		# 5. Fireplace meat cooking
		var fps := get_tree().get_nodes_in_group("fireplaces")
		for fp in fps:
			if is_instance_valid(fp) and global_position.distance_to(fp.global_position) < 60.0:
				if fp.cook_player_meat(self):
					EventBus.interaction_prompt_updated.emit("Cooked Meat on Campfire!")
					get_viewport().set_input_as_handled()
					return
	elif event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			state_machine.cycle_weapon(false)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			state_machine.cycle_weapon(true)

func _get_active_weapon() -> Item:
	if not is_instance_valid(inventory):
		return null
	var slot := PlayerInventory.EquipmentType.MAIN_WEAPON if weapon_state == PlayerStateMachine.WeaponState.MAIN_WEAPON else (PlayerInventory.EquipmentType.PISTOL if weapon_state == PlayerStateMachine.WeaponState.PISTOL else PlayerInventory.EquipmentType.MELEE_WEAPON)
	if slot < inventory.equipment_slots.size():
		return inventory.equipment_slots[slot]
	return null

func attack(target_dir: Vector2 = Vector2.ZERO) -> Dictionary:
	if is_dead or is_reloading:
		return {"success": false, "reason": "busy"}
	if target_dir == Vector2.ZERO:
		target_dir = last_direction

	if is_jammed:
		if has_node("/root/AudioManager"):
			AudioManager.play_empty_click(global_position)
		EventBus.interaction_prompt_updated.emit("Weapon Jammed! Press [R] to clear.")
		_attack_timer = 0.35
		return {"success": false, "reason": "jammed"}

	var current_w := _get_active_weapon()
	if current_w is RangedWeapon:
		var ranged_w := current_w as RangedWeapon
		var res: RangedWeaponResource = ranged_w.get_resource()
		if ranged_w.get_round_count() <= 0:
			if has_node("/root/AudioManager"):
				AudioManager.play_empty_click(global_position)
			_attack_timer = 0.35
			start_reload()
			return {"success": false, "reason": "no_ammo"}

		# Check for weapon jamming on low durability (< 25%)
		if ranged_w.durability < 25.0:
			var jam_chance: float = (25.0 - ranged_w.durability) * 0.8
			if randf() * 100.0 < jam_chance:
				is_jammed = true
				if has_node("/root/AudioManager"):
					AudioManager.play_empty_click(global_position)
				EventBus.weapon_jammed.emit(ranged_w.get_item_name())
				EventBus.interaction_prompt_updated.emit("Weapon Jammed! Press [R] to clear.")
				_attack_timer = 0.45
				return {"success": false, "reason": "jammed"}

		var res_dict := {"success": false}
		if CombatManager.instance:
			res_dict = CombatManager.instance.perform_attack(self, target_dir)
			if res_dict.get("success") == true:
				aim_focus = maxf(0.0, aim_focus - 0.45)
				if is_instance_valid(camera):
					camera.offset += -target_dir * 8.0
				if is_instance_valid(PlatformManager):
					PlatformManager.rumble(0, 0.15, 0.5, 0.4)

		var fire_interval := 0.15
		if res and res.attack_rate > 0.0:
			fire_interval = (60.0 / res.attack_rate) if res.attack_rate > 30.0 else (1.0 / maxf(0.2, res.attack_rate))
		_attack_timer = fire_interval
		update_weapon_hud()
		return res_dict
	else:
		if weapon_state == PlayerStateMachine.WeaponState.MELEE_WEAPON:
			state_machine.set_state("MeleeAttack")
		_attack_timer = 0.45
		var res_dict := {"success": false}
		if CombatManager.instance:
			res_dict = CombatManager.instance.perform_attack(self, target_dir)
		update_weapon_hud()
		return res_dict

func reload() -> bool:
	return start_reload()

func start_reload() -> bool:
	if is_dead or is_reloading:
		return false

	if is_jammed:
		is_jammed = false
		if has_node("/root/AudioManager"):
			AudioManager.play_door(false, true, global_position)
		EventBus.interaction_prompt_updated.emit("Weapon cleared.")
		_attack_timer = 0.3
		return true

	var current_w := _get_active_weapon()
	if not (current_w is RangedWeapon):
		if is_instance_valid(inventory):
			var main_w = inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] if inventory.equipment_slots.size() > PlayerInventory.EquipmentType.MAIN_WEAPON else null
			var sidearm = inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL] if inventory.equipment_slots.size() > PlayerInventory.EquipmentType.PISTOL else null
			if is_instance_valid(main_w) and main_w is RangedWeapon:
				state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
				current_w = main_w
			elif is_instance_valid(sidearm) and sidearm is RangedWeapon:
				state_machine.switch_weapon(PlayerStateMachine.WeaponState.PISTOL, true)
				current_w = sidearm
			else:
				return false
		else:
			return false

	var ranged_w := current_w as RangedWeapon
	var res: RangedWeaponResource = ranged_w.get_resource()
	if not res:
		return false

	if ranged_w.get_round_count() >= res.mag_size:
		EventBus.interaction_prompt_updated.emit("Magazine is full.")
		return false

	# Verify player has matching ammunition in inventory
	var has_ammo := false
	if is_instance_valid(inventory):
		for gear_item in inventory.equipment_slots:
			if is_instance_valid(gear_item) and gear_item is Gear:
				for sub in gear_item.slots:
					if is_instance_valid(sub) and sub is NumberItem:
						if res.ammo_type.has(sub.get_item_id()) and sub.number > 0:
							has_ammo = true
							break
					if has_ammo:
						break
			if has_ammo:
				break
	if not has_ammo:
		if has_node("/root/AudioManager"):
			AudioManager.play_empty_click(global_position)
		EventBus.interaction_prompt_updated.emit("No ammo available!")
		return false

	# Begin non-instant reload
	is_reloading = true
	reload_duration = res.reload_time if res.reload_time > 0.5 else 2.5
	reload_timer = reload_duration
	if has_node("/root/AudioManager"):
		AudioManager.play_reload(ranged_w.get_item_name(), global_position)
	EventBus.player_reload_started.emit(reload_duration)
	EventBus.interaction_prompt_updated.emit("Reloading %s..." % ranged_w.get_item_name())
	return true

func finish_reload() -> void:
	is_reloading = false
	reload_timer = 0.0
	if is_instance_valid(inventory):
		var slot := PlayerInventory.EquipmentType.MAIN_WEAPON if weapon_state == PlayerStateMachine.WeaponState.MAIN_WEAPON else PlayerInventory.EquipmentType.PISTOL
		if CombatManager.instance:
			CombatManager.instance.reload_equipped_weapon(inventory, slot)
		else:
			var w = inventory.equipment_slots[slot]
			if w is RangedWeapon:
				var res = w.get_resource()
				if res:
					for gear_item in inventory.equipment_slots:
						if is_instance_valid(gear_item) and gear_item is Gear:
							for i in range(gear_item.slots.size()):
								var sub_item = gear_item.slots[i]
								if is_instance_valid(sub_item) and sub_item is NumberItem:
									if res.ammo_type.has(sub_item.get_item_id()) and sub_item.number > 0:
										var needed: int = res.mag_size - w.get_round_count()
										var take: int = mini(sub_item.number, needed)
										if take > 0:
											w.reload(sub_item)
											if sub_item.number <= 0:
												gear_item.slots[i] = null
												sub_item.queue_free()
										if w.get_round_count() >= res.mag_size:
											break
							if w.get_round_count() >= res.mag_size:
								break
					inventory.update_inventory_ui()
	EventBus.player_reload_finished.emit()
	update_weapon_hud()

func cancel_reload() -> void:
	if not is_reloading:
		return
	is_reloading = false
	reload_timer = 0.0
	EventBus.player_reload_canceled.emit()
	EventBus.interaction_prompt_updated.emit("Reload canceled.")

func update_weapon_hud() -> void:
	if not is_instance_valid(inventory):
		EventBus.weapon_ammo_changed.emit("Unarmed", 0, 0)
		return
	var main_w = inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] if inventory.equipment_slots.size() > PlayerInventory.EquipmentType.MAIN_WEAPON else null
	var pistol = inventory.equipment_slots[PlayerInventory.EquipmentType.PISTOL] if inventory.equipment_slots.size() > PlayerInventory.EquipmentType.PISTOL else null
	var melee = inventory.equipment_slots[PlayerInventory.EquipmentType.MELEE_WEAPON] if inventory.equipment_slots.size() > PlayerInventory.EquipmentType.MELEE_WEAPON else null
	
	if weapon_state == PlayerStateMachine.WeaponState.MAIN_WEAPON and is_instance_valid(main_w):
		var wname = main_w.get_item_name()
		var count = main_w.get_round_count() if main_w is RangedWeapon else 0
		var max_count = main_w.get_max_round_count() if main_w is RangedWeapon else 0
		EventBus.weapon_ammo_changed.emit(str(wname), count, max_count)
	elif weapon_state == PlayerStateMachine.WeaponState.PISTOL and is_instance_valid(pistol):
		var wname = pistol.get_item_name()
		var count = pistol.get_round_count() if pistol is RangedWeapon else 0
		var max_count = pistol.get_max_round_count() if pistol is RangedWeapon else 0
		EventBus.weapon_ammo_changed.emit(str(wname), count, max_count)
	elif is_instance_valid(melee):
		var wname = melee.get_item_name()
		EventBus.weapon_ammo_changed.emit(str(wname), 0, 0)
	elif is_instance_valid(main_w):
		var wname = main_w.get_item_name()
		var count = main_w.get_round_count() if main_w is RangedWeapon else 0
		var max_count = main_w.get_max_round_count() if main_w is RangedWeapon else 0
		EventBus.weapon_ammo_changed.emit(str(wname), count, max_count)
	elif is_instance_valid(pistol):
		var wname = pistol.get_item_name()
		var count = pistol.get_round_count() if pistol is RangedWeapon else 0
		var max_count = pistol.get_max_round_count() if pistol is RangedWeapon else 0
		EventBus.weapon_ammo_changed.emit(str(wname), count, max_count)
	else:
		EventBus.weapon_ammo_changed.emit("Unarmed", 0, 0)

func take_damage(amount: float, attacker: Node = null) -> void:
	last_hit_blocked = false
	if is_dead:
		return
	# Blocker perk: 20% chance to block enemy melee attacks
	if has_node("/root/PerkManager") and PerkManager.has_perk("blocker"):
		var is_melee_attacker: bool = false
		if attacker != null:
			if attacker.is_in_group("zombie") or attacker.is_in_group("predator"):
				is_melee_attacker = true
			elif attacker.is_in_group("bandit") and "equipped_weapon" in attacker:
				is_melee_attacker = not (attacker.equipped_weapon is RangedWeapon)
		if is_melee_attacker and randf() < 0.20:
			last_hit_blocked = true
			if has_node("/root/AudioManager"):
				AudioManager.play_ui(AudioManager.SFX_PAD_PAGE)
			return
	if is_instance_valid(PlatformManager):
		PlatformManager.rumble(0, 0.2, 0.8, 0.7)
	if status:
		status.health = maxf(0.0, status.health - amount)
		_on_status_changed()
		if status.health <= 0.0:
			_on_player_died()

func _on_status_changed() -> void:
	EventBus.player_health_changed.emit(status.health, status.max_health)
	EventBus.player_hunger_changed.emit(status.hunger, status.MAX_STATUS_VALUE)
	EventBus.player_thirst_changed.emit(status.thirst, status.MAX_STATUS_VALUE)
	EventBus.player_temperature_changed.emit(status.temperature, status.MAX_STATUS_VALUE)

func _on_player_died() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	set_physics_process(false)
	
	# Death visual pose (lay down rotated)
	var sprites = get_node_or_null("Sprites")
	if sprites:
		sprites.rotation_degrees = 90.0
		sprites.modulate = Color(0.6, 0.6, 0.6, 1.0)
	
	# Play authentic death sound
	var death_audio = AudioStreamPlayer.new()
	death_audio.bus = "Master"
	var death_sfx = load("res://asset/media/effect/body_1.ogg")
	if death_sfx:
		death_audio.stream = death_sfx
		add_child(death_audio)
		death_audio.play()
		
	print("Player has died. Triggering Game Over.")
	GameState.trigger_game_over("You died from your injuries")

# --- Save / Load Serialization ---
func serialize() -> Dictionary:
	return {
		"position_x": global_position.x,
		"position_y": global_position.y,
		"health": status.health,
		"hunger": status.hunger,
		"thirst": status.thirst,
		"temperature": status.temperature,
		"stamina": status.stamina,
		"is_bleeding": status.is_bleeding,
		"is_sick": status.is_sick,
		"is_shivering": status.is_shivering,
		"skin_path": current_skin_path,
		"weapon_state": int(weapon_state),
		"inventory": inventory.serialize() if is_instance_valid(inventory) else []
	}

func deserialize(data: Dictionary) -> void:
	global_position = Vector2(data.get("position_x", 0.0), data.get("position_y", 0.0))
	var saved_hp: float = float(data.get("health", status.max_health))
	if saved_hp <= 0.0:
		saved_hp = float(status.max_health)
	status.health = saved_hp
	status.hunger = data.get("hunger", status.MAX_STATUS_VALUE)
	status.thirst = data.get("thirst", status.MAX_STATUS_VALUE)
	status.temperature = data.get("temperature", status.MAX_STATUS_VALUE)
	status.stamina = data.get("stamina", status.MAX_STATUS_VALUE)
	status.is_bleeding = data.get("is_bleeding", false)
	status.is_sick = data.get("is_sick", false)
	status.is_shivering = data.get("is_shivering", false)
	var saved_skin: String = str(data.get("skin_path", ""))
	if saved_skin != "":
		set_skin(saved_skin)
	if data.has("inventory") and is_instance_valid(inventory):
		inventory.deserialize(data["inventory"])
	if data.has("weapon_state") and is_instance_valid(state_machine):
		state_machine.switch_weapon(int(data["weapon_state"]) as PlayerStateMachine.WeaponState, true)
	is_dead = false
	set_physics_process(true)
	var sprites = get_node_or_null("Sprites")
	if sprites:
		sprites.rotation_degrees = 0.0
		sprites.modulate = Color.WHITE
	update_weapon_hud()
	_on_status_changed()
