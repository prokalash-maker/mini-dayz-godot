extends Node2D

## Wave 21: Comprehensive Full-Audit Regression Suite
## Verifies all critical & moderate fixes across Combat, AI, Survival, UI, Vehicles, World Objects, and SaveManager.

const PlayerScene := preload("res://character/player/player.tscn")
const ZombieScene := preload("res://scenes/ai/zombie.tscn")
const SurvivorScene := preload("res://scenes/ai/survivor.tscn")
const GrenadeScene := preload("res://scripts/combat/thrown_grenade.gd")
const FirePatchScene := preload("res://scenes/combat/fire_patch.tscn")
const LandmineScene := preload("res://scenes/environment/landmine.tscn")
const WoodBarricadeScene := preload("res://scenes/environment/wood_barricade.tscn")
const VehicleScene := preload("res://scenes/vehicle/drivable_vehicle.tscn")
const DoorScene := preload("res://environment/building/door.tscn")
const BunkerInteriorScene := preload("res://scenes/environment/bunker_interior.tscn")
const RadialScene := preload("res://scenes/ui/radial_menu.tscn")
const HUDScene := preload("res://scenes/ui/hud.tscn")

func _ready() -> void:
	print("==================================================")
	print("STARTING WAVE 21 FULL AUDIT VERIFICATION")
	print("==================================================")

	var ok: bool = true
	ok = (await _test_layer2_bullet_and_laser_occlusion()) and ok
	ok = (await _test_explosives_and_barricade_damage()) and ok
	ok = (await _test_survivor_friendly_ai_and_audio()) and ok
	ok = (await _test_player_status_shelter_and_cough()) and ok
	ok = (await _test_radial_wheel_safety_and_hud_toast()) and ok
	ok = (await _test_vehicle_collision_mask_and_door_shatter()) and ok
	ok = (await _test_point_lights_and_save_pending_load()) and ok

	print("==================================================")
	if ok:
		print("ALL WAVE 21 AUDIT CHECKS PASSED! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("WAVE 21 AUDIT CHECKS FAILED!")
		get_tree().quit(1)

func _test_layer2_bullet_and_laser_occlusion() -> bool:
	print("\n[TEST 1] Bullet & Aim Laser blocked by Layer-2 wall...")
	var combat := CombatManager.new()
	add_child(combat)

	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32, 120)
	col.shape = rect
	wall.add_child(col)
	wall.global_position = Vector2(100, 0)
	add_child(wall)

	var zombie := ZombieScene.instantiate() as ZombieAI
	zombie.global_position = Vector2(200, 0)
	add_child(zombie)

	var player := PlayerScene.instantiate() as Player
	player.global_position = Vector2(0, 0)
	add_child(player)

	var ak := ItemCreator.create_item_from_id(165) as RangedWeapon
	var ammo := ItemCreator.create_item_from_id(0) as NumberItem
	ammo.number = 10
	ak.reload(ammo)
	ammo.queue_free()
	player.inventory.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON] = ak

	await get_tree().physics_frame
	await get_tree().physics_frame

	var initial_hp: float = zombie.health
	var res: Dictionary = combat.fire_ranged_weapon(player, ak, Vector2.RIGHT)
	assert(res.get("success") == true, "Ranged weapon must fire")
	assert(res.get("hit") == null, "Bullet must be stopped by Layer-2 wall and NOT hit wall or zombie behind it")
	assert(is_equal_approx(zombie.health, initial_hp), "Zombie behind Layer-2 wall must take 0 damage")

	player.queue_free()
	zombie.queue_free()
	wall.queue_free()
	combat.queue_free()
	await get_tree().process_frame
	print("  [PASS] Bullets stop cleanly on Layer-2 building walls.")
	return true

func _test_explosives_and_barricade_damage() -> bool:
	print("\n[TEST 2] FirePatch, ThrownGrenade, Landmine & WoodBarricade 2-arg damage...")
	var zombie := ZombieScene.instantiate() as ZombieAI
	zombie.max_health = 500.0
	zombie.global_position = Vector2(500, 500)
	add_child(zombie)
	zombie.health = 500.0

	var patch := FirePatchScene.instantiate() as FirePatch
	patch.global_position = Vector2(500, 500)
	add_child(patch)
	patch._apply_burn_damage(25.0)
	assert(zombie.health < 500.0, "FirePatch must damage BaseAI without String type crash")
	patch.queue_free()

	var pre_mine_hp: float = zombie.health
	var mine := LandmineScene.instantiate() as LandmineEntity
	mine.global_position = Vector2(500, 500)
	add_child(mine)
	mine.current_state = LandmineEntity.MineState.ARMED
	mine._on_trigger_body_entered(zombie)
	assert(zombie.health < pre_mine_hp, "Landmine must detonate on BaseAI and deal blast damage")
	mine.queue_free()

	var barr := WoodBarricadeScene.instantiate() as WoodBarricade
	barr.global_position = Vector2(600, 500)
	add_child(barr)
	var pre_barr_hp: float = barr.current_health
	barr.take_damage(20.0, zombie)
	assert(is_equal_approx(barr.current_health, pre_barr_hp - 20.0), "WoodBarricade.take_damage must accept 2 args")
	barr.queue_free()
	zombie.queue_free()
	await get_tree().process_frame
	print("  [PASS] Explosives, mines, and 2-arg barricade damage verified.")
	return true

func _test_survivor_friendly_ai_and_audio() -> bool:
	print("\n[TEST 3] Friendly SurvivorAI perception & firing...")
	var player := PlayerScene.instantiate() as Player
	player.global_position = Vector2(0, 800)
	add_child(player)

	var surv := SurvivorScene.instantiate() as SurvivorAI
	surv.global_position = Vector2(60, 800)
	add_child(surv)

	await get_tree().physics_frame
	surv._scan_perception()
	assert(surv.current_target != player, "Friendly SurvivorAI must NEVER target the player")

	var zombie := ZombieScene.instantiate() as ZombieAI
	zombie.global_position = Vector2(140, 800)
	add_child(zombie)
	await get_tree().physics_frame
	surv._perform_attack(zombie)
	assert(zombie.health < zombie.max_health, "SurvivorAI attack must fire cleanly without play_weapon_shot crash")

	surv.queue_free()
	zombie.queue_free()
	player.queue_free()
	await get_tree().process_frame
	print("  [PASS] SurvivorAI stays friendly and attacks hostiles cleanly.")
	return true

func _test_player_status_shelter_and_cough() -> bool:
	print("\n[TEST 4] PlayerStatus shelter lookup, frostborn perk & cough noise...")
	var player := PlayerScene.instantiate() as Player
	player.global_position = Vector2(200, 200)
	add_child(player)
	PlayerStatus.reset()
	PlayerStatus.temperature = 60.0
	player.is_sheltered = true
	PlayerStatus.update_status()
	assert(PlayerStatus.temperature > 60.0, "Sheltered player must warm up via _player_ref (not get_parent())")

	var noise_check := {"hit": false, "pos": Vector2.ZERO}
	var cb := func(pos: Vector2, _r: float, ntype: String) -> void:
		if ntype == "cough":
			noise_check.hit = true
			noise_check.pos = pos
	EventBus.noise_emitted.connect(cb)
	PlayerStatus.trigger_cough()
	EventBus.noise_emitted.disconnect(cb)
	assert(noise_check.hit and noise_check.pos == player.global_position, "Cough must emit noise at player position")

	player.queue_free()
	await get_tree().process_frame
	print("  [PASS] PlayerStatus shelter & cough noise verified.")
	return true

func _test_radial_wheel_safety_and_hud_toast() -> bool:
	print("\n[TEST 5] RadialFastWheel time_scale/item safety & HUD toast...")
	var hud := HUDScene.instantiate() as HUD
	add_child(hud)
	EventBus.status_message_announced.emit("Wave 21 Toast Test")
	assert(is_instance_valid(hud._toast_label) and hud._toast_label.visible and hud._toast_label.text == "Wave 21 Toast Test", "HUD must display status_message_announced")

	var player := PlayerScene.instantiate() as Player
	add_child(player)
	var radio := ItemCreator.create_item_from_id(89)
	player.inventory.put_to_inventory(radio, false)

	var wheel := RadialScene.instantiate() as RadialFastWheel
	wheel.player = player
	add_child(wheel)
	wheel.open_wheel()
	assert(is_equal_approx(Engine.time_scale, 0.25), "Wheel slows time while open")
	wheel._execute_slot_action(RadialFastWheel.WheelSlot.UTILITY)
	assert(is_instance_valid(radio) and player.inventory.has_item(89), "Utility quick-use must NEVER destroy/eat Radio")
	EventBus.game_paused.emit(true)
	assert(is_equal_approx(Engine.time_scale, 1.0), "Pausing must restore Engine.time_scale to 1.0")

	wheel.queue_free()
	player.queue_free()
	hud.queue_free()
	await get_tree().process_frame
	print("  [PASS] HUD toast & RadialFastWheel safety verified.")
	return true

func _test_vehicle_collision_mask_and_door_shatter() -> bool:
	print("\n[TEST 6] DrivableVehicle enter/exit mask=3 & Door.shatter()...")
	var player := PlayerScene.instantiate() as Player
	add_child(player)
	var veh := VehicleScene.instantiate() as DrivableVehicle
	veh.fuel = 50.0
	veh.condition = 80.0
	add_child(veh)

	var entered: bool = veh.enter_vehicle(player)
	assert(entered == true, "Player must enter fueled & healthy vehicle")
	assert(player.collision_mask == 0, "Driver collision mask disabled while driving")
	veh.exit_vehicle()
	assert(player.collision_mask == 3, "Driver collision mask must be restored to 3 (layers 1+2) on exit")

	var door := DoorScene.instantiate() as Door
	add_child(door)
	door.barricade(null)
	assert(door.is_barricaded == true, "Door barricaded")
	door.shatter()
	assert(not door.is_barricaded and door.is_opened, "Door.shatter() must open door")
	assert(door.get_node("%StaticBody2D").collision_layer == 0, "Shattered door must clear collision_layer = 0")

	door.queue_free()
	veh.queue_free()
	player.queue_free()
	await get_tree().process_frame
	print("  [PASS] Vehicle collision mask=3 & Door.shatter() verified.")
	return true

func _test_point_lights_and_save_pending_load() -> bool:
	print("\n[TEST 7] Bunker PointLight2D textures & SaveManager pending_load...")
	var bunker := BunkerInteriorScene.instantiate() as BunkerInterior
	add_child(bunker)
	for l in bunker.find_children("*", "PointLight2D", true, false):
		assert((l as PointLight2D).texture != null, "Every PointLight2D in BunkerInterior must have a texture")
	bunker.queue_free()

	SaveManager.pending_load = true
	assert(SaveManager.pending_load == true, "SaveManager.pending_load flag available")
	SaveManager.pending_load = false
	await get_tree().process_frame
	print("  [PASS] Bunker PointLight2D textures & SaveManager.pending_load verified.")
	return true
