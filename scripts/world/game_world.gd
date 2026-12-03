extends Node2D

class_name GameWorld

## GameWorld: Master playable world scene orchestrator.
## Combines procedural ground/roads, Y-sorted entities, player, inventory UI, and HUD.

@onready var ground: Node2D = $Ground
@onready var entities_container: Node2D = $Entities
@onready var items_container: Node2D = $Entities/Items
@onready var player: Player = $Entities/Player
@onready var hud: Control = $CanvasLayer/HUD
@onready var inventory_ui: Control = $CanvasLayer/InventoryUI
@onready var loot_system: LootSystem = $LootSystem
@onready var chunk_manager: ChunkManager = $ChunkManager
@onready var day_night_cycle: DayNightCycle = $DayNightCycle
@onready var weather_system: WeatherSystem = $WeatherSystem

const WaterPumpScene := preload("res://scenes/environment/water_pump.tscn")
const FuelTankScene := preload("res://scenes/environment/fuel_tank.tscn")
const SecretTankScene := preload("res://scenes/environment/secret_tank.tscn")
const PlaneCrashScene := preload("res://scenes/environment/plane_crash.tscn")
const BiowasteZoneScene := preload("res://scenes/environment/biowaste_zone.tscn")
const DrivableVehicleScene := preload("res://scenes/vehicle/drivable_vehicle.tscn")
const PredatorSiteScene := preload("res://scenes/environment/predator_site.tscn")
const MonolithSiteScene := preload("res://scenes/environment/monolith_site.tscn")
const RadioSiteScene := preload("res://scenes/environment/radio_site.tscn")
const BunkerEntranceScene := preload("res://scenes/environment/bunker_entrance.tscn")
const BunkerInteriorScene := preload("res://scenes/environment/bunker_interior.tscn")
const CheckpointSiteScene := preload("res://scenes/environment/checkpoint_site.tscn")

func _ready() -> void:
	y_sort_enabled = true
	entities_container.y_sort_enabled = true
	if items_container:
		items_container.y_sort_enabled = true
	
	# Position player at first valid settlement or center of world
	_position_player_on_start()
	
	# Seed world loot
	_seed_world_loot()
	
	# Spawn world stations (water pumps, fuel cisterns) and secret easter egg locations
	_spawn_world_stations_and_secrets()
	
	# Initialize chunk streaming
	if chunk_manager and player:
		chunk_manager.setup(player, ground)
	
	# Initialize inventory UI
	if inventory_ui and player:
		inventory_ui.setup(player)
		inventory_ui.visible = false
	
	# Connect global events
	EventBus.game_over.connect(_on_game_over)
	
	# Register world with SaveManager
	SaveManager.register_provider("world", self)
	if SaveManager.pending_load:
		SaveManager.pending_load = false
		SaveManager.load_game()
	print("GameWorld initialized and ready.")

func _exit_tree() -> void:
	if EventBus.game_over.is_connected(_on_game_over):
		EventBus.game_over.disconnect(_on_game_over)
	if has_node("/root/SaveManager"):
		SaveManager.unregister_provider("world")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		EventBus.toggle_inventory.emit()
	elif event.is_action_pressed("map"):
		EventBus.toggle_minimap.emit()
	elif event.is_action_pressed("pause_menu"):
		EventBus.toggle_pause_menu.emit()

func _seed_world_loot() -> void:
	if not loot_system or not items_container:
		return
	if ground and "locations" in ground and ground.locations is Array:
		var rng: RandomNumberGenerator = null
		if "rng" in ground and ground.rng is RandomNumberGenerator:
			rng = ground.rng
		loot_system.populate_world_loot(ground.locations, items_container, rng)
		loot_system.populate_building_loot(ground, items_container, rng)
		
	# Spawn starter survival supplies and starter weapon directly adjacent to player (first island New Game only)
	if is_instance_valid(player) and loot_system and items_container and not SaveManager.pending_load and not SaveManager.has_character_profile():
		loot_system.spawn_item(23, player.global_position + Vector2(28, 0), items_container, 2)  # 2x Bandage
		loot_system.spawn_item(58, player.global_position + Vector2(-28, 0), items_container, 1) # Apple
		loot_system.spawn_item(82, player.global_position + Vector2(0, 28), items_container, 1)  # Water bottle
		loot_system.spawn_item(151, player.global_position + Vector2(0, -28), items_container, 1) # Hatchet
		loot_system.spawn_item(143, player.global_position + Vector2(-36, -20), items_container, 1) # Bag (Backpack)
		loot_system.spawn_item(191, player.global_position + Vector2(36, -20), items_container, 1) # Kolt 1911 Pistol
		loot_system.spawn_item(9, player.global_position + Vector2(36, 20), items_container, 20)  # 20x .45 ACP Ammo

func _spawn_world_stations_and_secrets() -> void:
	if not ground or not ("locations" in ground) or not (ground.locations is Array):
		return
		
	var water_pumps_spawned := 0
	var fuel_tanks_spawned := 0
	
	for loc in ground.locations:
		var loc_type: int = loc.get("type", 0)
		var hotspot: Vector2 = loc.get("hotspot", Vector2.ZERO)
		
		# 1 = VILLAGE: spawn water pump
		if loc_type == 1 and water_pumps_spawned < 4:
			var pump := WaterPumpScene.instantiate() as WaterPump
			pump.global_position = hotspot + Vector2(400, 400)
			add_child(pump)
			water_pumps_spawned += 1
			
		# 2 = CITY / GAS STATION: spawn fuel cistern
		elif loc_type == 2 and fuel_tanks_spawned < 3:
			var tank := FuelTankScene.instantiate() as FuelTank
			tank.global_position = hotspot + Vector2(300, 300)
			add_child(tank)
			fuel_tanks_spawned += 1

	# Spawn Secret Easter Eggs in remote wilderness areas
	var tank_site := SecretTankScene.instantiate() as SecretTank
	tank_site.global_position = Vector2(8500, 8500)
	add_child(tank_site)
	
	var plane_site := PlaneCrashScene.instantiate() as PlaneCrash
	plane_site.global_position = Vector2(16500, 12000)
	add_child(plane_site)
	
	var bio_site := BiowasteZoneScene.instantiate() as BiowasteZone
	bio_site.global_position = Vector2(12000, 18500)
	add_child(bio_site)

	# Spawn Secret POIs (Monolith Obelisk, DayZ Radio Tower)
	var monolith_site := MonolithSiteScene.instantiate() as MonolithSite
	monolith_site.global_position = Vector2(6500, 8500)
	add_child(monolith_site)

	var radio_site := RadioSiteScene.instantiate() as RadioSite
	radio_site.global_position = Vector2(21000, 7500)
	add_child(radio_site)

	# Spawn Secret Predator Easter Egg deep in the secluded forest
	var predator_site = PredatorSiteScene.instantiate()
	predator_site.global_position = Vector2(4500, 22000)
	add_child(predator_site)

	# Spawn Drivable Vehicles on roadside locations
	var uaz := DrivableVehicleScene.instantiate() as DrivableVehicle
	uaz.vehicle_type = DrivableVehicle.VehicleType.UAZ
	uaz.global_position = Vector2(14800, 14200)
	add_child(uaz)

	var volga := DrivableVehicleScene.instantiate() as DrivableVehicle
	volga.vehicle_type = DrivableVehicle.VehicleType.VOLGA
	volga.global_position = Vector2(13500, 15000)
	add_child(volga)

	# Spawn Subterranean Military Bunker and Entrance
	var bunker_int = BunkerInteriorScene.instantiate()
	bunker_int.global_position = Vector2(35000, 35000)
	add_child(bunker_int)

	var bunker_ent = BunkerEntranceScene.instantiate()
	bunker_ent.global_position = Vector2(17800, 19200)
	bunker_ent.interior_spawn_pos = bunker_int.global_position + Vector2(0, 40)
	bunker_int.surface_return_pos = bunker_ent.global_position + Vector2(0, 48)
	add_child(bunker_ent)

	# Spawn Military Checkpoints along road arteries
	var cp1 = CheckpointSiteScene.instantiate()
	cp1.global_position = Vector2(11200, 14280)
	add_child(cp1)

	var cp2 = CheckpointSiteScene.instantiate()
	cp2.global_position = Vector2(17500, 11200)
	add_child(cp2)

func _position_player_on_start() -> void:
	var map_mid := 14280.0
	var spawn_pos := Vector2(map_mid, map_mid)
	if ground and "locations" in ground and ground.locations is Array:
		for loc in ground.locations:
			var t: int = loc.get("type", 0)
			# Find first settlement: 1=VILLAGE, 2=CITY, 3=MILITARY, 4=HOSPITAL, 5=FIRESTATION
			if t in [1, 2, 3, 4, 5]:
				var hotspot: Vector2 = loc.get("hotspot", Vector2.ZERO)
				spawn_pos = hotspot + Vector2(510, 510)
				break
	player.global_position = spawn_pos
	
	if SaveManager.pending_load:
		# SaveManager.load_game() will restore player position, gear, and skin once providers are ready
		if has_node("/root/CharacterManager"):
			CharacterManager.apply_skin_only(player, GameState.selected_character_id)
	elif SaveManager.has_character_profile():
		var profile := SaveManager.load_character_profile()
		if not profile.is_empty():
			player.deserialize(profile)
			if profile.has("perks") and has_node("/root/PerkManager"):
				PerkManager.deserialize(profile["perks"])
			if profile.has("islands_cleared"):
				GameState.islands_cleared = int(profile["islands_cleared"])
			player.global_position = spawn_pos
			print("Player character profile restored for new island! Preserved perks and gear loaded.")
			EventBus.status_message_announced.emit("Arrived on new procedural island! Your saved gear, weapons, and perks are intact.")
	else:
		if has_node("/root/CharacterManager"):
			CharacterManager.apply_character_to_player(player, GameState.selected_character_id)
	print("Player spawned at world position: ", player.global_position)
	EventBus.player_spawned.emit(player)

func evacuate_to_next_island() -> void:
	print("GameWorld: Evacuation in progress...")
	if is_instance_valid(player):
		SaveManager.save_character_profile(player)
	
	var engine_sfx := load("res://asset/media/car/car_engine_start_volga.ogg") as AudioStream
	if engine_sfx and is_instance_valid(AudioManager):
		AudioManager.play_ui(engine_sfx)
		
	EventBus.status_message_announced.emit("EVACUATION SUCCESSFUL! Generating new procedural world...")
	EventBus.interaction_prompt_updated.emit("Evacuating...")
	
	var next_seed := int(Time.get_ticks_msec()) + randi()
	GameState.world_seed = next_seed
	if "map_seed" in ground:
		ground.map_seed = next_seed
	call_deferred("_reload_for_next_island")

func _reload_for_next_island() -> void:
	get_tree().reload_current_scene()

func _on_game_over(reason: String) -> void:
	print("Game Over triggered in GameWorld: ", reason)

# --- Save / Load Serialization ---
func serialize() -> Dictionary:
	return {
		"world_seed": GameState.world_seed,
		"elapsed_time": GameState.time_survived
	}

func deserialize(data: Dictionary) -> void:
	if data.has("world_seed"):
		GameState.world_seed = data["world_seed"]
