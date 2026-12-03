extends Node

## AudioManager: Centralized Sound & Audio System for Mini DayZ
## Manages SFX pools, surface-based footsteps, weapon audio, ambient loops,
## and UI interaction sounds.

# Footstep audio streams
const FOOTSTEPS_GRASS := [
	preload("res://asset/media/action/run_1.ogg"),
	preload("res://asset/media/action/run_2.ogg"),
	preload("res://asset/media/action/run_3.ogg"),
	preload("res://asset/media/action/run_4.ogg"),
]

const FOOTSTEPS_SAND := [
	preload("res://asset/media/action/sand_run_1.ogg"),
	preload("res://asset/media/action/sand_run_2.ogg"),
	preload("res://asset/media/action/sand_run_3.ogg"),
	preload("res://asset/media/action/sand_run_4.ogg"),
]

const FOOTSTEPS_CONCRETE := [
	preload("res://asset/media/action/concrete_run_1.ogg"),
	preload("res://asset/media/action/concrete_run_2.ogg"),
	preload("res://asset/media/action/concrete_run_3.ogg"),
	preload("res://asset/media/action/concrete_run_4.ogg"),
]

const FOOTSTEPS_FOREST := [
	preload("res://asset/media/action/forest_run_1.ogg"),
	preload("res://asset/media/action/forest_run_2.ogg"),
	preload("res://asset/media/action/forest_run_3.ogg"),
	preload("res://asset/media/action/forest_run_4.ogg"),
]

# Action & Combat SFX
const SFX_PUNCH_SWIPES := [
	preload("res://asset/media/action/punch_swipes_0.ogg"),
	preload("res://asset/media/action/punch_swipes_1.ogg"),
]

const SFX_CHOP := [
	preload("res://asset/media/action/chop_1.ogg"),
	preload("res://asset/media/action/chop_2.ogg"),
	preload("res://asset/media/action/chop_3.ogg"),
	preload("res://asset/media/action/chop_4.ogg"),
]

const SFX_RELOAD_PISTOL := preload("res://asset/media/action/reload_pistol.ogg")
const SFX_RELOAD_RIFLE := preload("res://asset/media/action/reload_rifle.ogg")
const SFX_RELOAD_BOW := preload("res://asset/media/weapon/bow_reload.ogg")
const SFX_RELOAD_FNX45 := preload("res://asset/media/weapon/fnx45_reload.ogg")
const SFX_EMPTY_CLICK := preload("res://asset/media/effect/empty_click.ogg")

# Doors
const SFX_DOOR_OPEN := preload("res://asset/media/action/open_door.ogg")
const SFX_DOOR_CLOSE := preload("res://asset/media/action/close_door.ogg")
const SFX_DOOR_OPEN_METAL := preload("res://asset/media/action/open_door_metal.ogg")
const SFX_DOOR_CLOSE_METAL := preload("res://asset/media/action/close_door_metal.ogg")
const SFX_CAR_DOOR_OPEN := preload("res://asset/media/car/car_door_open.ogg")
const SFX_CAR_DOOR_CLOSE := preload("res://asset/media/car/car_door_close.ogg")

# Items
const SFX_PICK := [
	preload("res://asset/media/action/pick_1.ogg"),
	preload("res://asset/media/action/pick_2.ogg"),
]
const SFX_GEAR_PICK := preload("res://asset/media/action/gearpick.ogg")
const SFX_DROP := [
	preload("res://asset/media/action/drop_1.ogg"),
	preload("res://asset/media/action/drop_2.ogg"),
]
const SFX_GEAR_DROP := [
	preload("res://asset/media/action/geardrop_1.ogg"),
	preload("res://asset/media/action/geardrop_2.ogg"),
]

# Consumables
const SFX_BANDAGE := preload("res://asset/media/action/bandage.ogg")
const SFX_EAT_CRUNCHY := preload("res://asset/media/action/eatingcrunchy_0.ogg")
const SFX_EAT_SOFT := preload("res://asset/media/action/eatingsoft_0.ogg")
const SFX_DRINK_SODA := preload("res://asset/media/action/drinksoda_0.ogg")
const SFX_DRINK_CANTEEN := preload("res://asset/media/action/md_canteen_fill.ogg")
const SFX_VITAMINS := preload("res://asset/media/action/vitamins.ogg")
const SFX_BODY_HIT := [
	preload("res://asset/media/effect/body_1.ogg"),
	preload("res://asset/media/effect/body_2.ogg"),
]

# UI
const SFX_PAD_OPEN := preload("res://asset/media/effect/pad_open.ogg")
const SFX_PAD_PAGE := preload("res://asset/media/effect/pad_page.ogg")
const SFX_CRAFTING := preload("res://asset/media/action/crafting.ogg")
const SFX_TEAR_FABRIC := preload("res://asset/media/action/tear_fabric.ogg")
const SFX_TENTPACK := preload("res://asset/media/action/tentpack.ogg")
const SFX_MATCH_BURN := preload("res://asset/media/action/match_burn.ogg")
const SFX_MEAT_COOK := preload("res://asset/media/action/meat_cook.ogg")
const SFX_FIREPLACE_LOOP := preload("res://asset/media/environment/fireplace_loop.ogg")

# Audio Players Pool
const POOL_SIZE := 16
var _sfx_players: Array[AudioStreamPlayer2D] = []
var _ui_player: AudioStreamPlayer

# Weapon SFX Cache
var _weapon_sfx_cache: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Instantiate 2D sound pool
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer2D.new()
		p.name = "SFX_Player_%d" % i
		p.bus = "Master"
		p.max_distance = 1200.0
		add_child(p)
		_sfx_players.append(p)
		
	# Dedicated UI player
	_ui_player = AudioStreamPlayer.new()
	_ui_player.name = "UI_AudioPlayer"
	_ui_player.bus = "Master"
	add_child(_ui_player)
	
	_load_weapon_sounds()
	
	# Connect to global events
	EventBus.inventory_opened.connect(_on_inventory_audio)
	EventBus.inventory_closed.connect(_on_inventory_audio)
	EventBus.toggle_minimap.connect(_on_minimap_audio)
	EventBus.item_used.connect(_on_item_used)
	EventBus.item_dropped.connect(_on_item_dropped_audio)
	EventBus.item_picked_up.connect(_on_item_picked_up_audio)

func _exit_tree() -> void:
	if EventBus.inventory_opened.is_connected(_on_inventory_audio):
		EventBus.inventory_opened.disconnect(_on_inventory_audio)
	if EventBus.inventory_closed.is_connected(_on_inventory_audio):
		EventBus.inventory_closed.disconnect(_on_inventory_audio)
	if EventBus.toggle_minimap.is_connected(_on_minimap_audio):
		EventBus.toggle_minimap.disconnect(_on_minimap_audio)
	if EventBus.item_used.is_connected(_on_item_used):
		EventBus.item_used.disconnect(_on_item_used)
	if EventBus.item_dropped.is_connected(_on_item_dropped_audio):
		EventBus.item_dropped.disconnect(_on_item_dropped_audio)
	if EventBus.item_picked_up.is_connected(_on_item_picked_up_audio):
		EventBus.item_picked_up.disconnect(_on_item_picked_up_audio)

func _on_inventory_audio() -> void:
	play_ui(SFX_PAD_OPEN)

func _on_minimap_audio() -> void:
	play_ui(SFX_PAD_PAGE)

func _on_item_dropped_audio(_item_data: Dictionary, pos: Vector2) -> void:
	play_item_drop(false, pos)

func _on_item_picked_up_audio(_item_data: Variant) -> void:
	if not SFX_PICK.is_empty():
		play_ui(SFX_PICK.pick_random())

func _on_item_used(data: Dictionary) -> void:
	var action: String = data.get("action", "")
	match action:
		"bandage":
			play_ui(SFX_BANDAGE)
		"vitamins", "tetracycline":
			play_ui(SFX_VITAMINS)
		"drink", "canteen":
			play_ui(SFX_DRINK_SODA)
		"consume":
			play_ui(SFX_EAT_SOFT)
		_:
			play_ui(SFX_EAT_SOFT)

func _get_free_player() -> AudioStreamPlayer2D:
	for p in _sfx_players:
		if not p.playing:
			return p
	# Reuse the first one if all busy
	return _sfx_players[0]

func play_2d(stream: AudioStream, pos: Vector2, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not stream:
		return
	if "loop" in stream and stream.get("loop") == true:
		stream.set("loop", false)
	var player := _get_free_player()
	player.global_position = pos
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()

func play_ui(stream: AudioStream, volume_db: float = -2.0) -> void:
	if not stream or not _ui_player:
		return
	if "loop" in stream and stream.get("loop") == true:
		stream.set("loop", false)
	_ui_player.stream = stream
	_ui_player.volume_db = volume_db
	_ui_player.play()

## Play surface-dependent footstep
func play_footstep(surface: String, pos: Vector2, is_sprinting: bool = false) -> void:
	var pool: Array = []
	match surface:
		"sand":
			pool = FOOTSTEPS_SAND
		"concrete":
			pool = FOOTSTEPS_CONCRETE
		"forest":
			pool = FOOTSTEPS_FOREST
		_:
			pool = FOOTSTEPS_GRASS
			
	if pool.is_empty():
		return
	var sound: AudioStream = pool.pick_random() as AudioStream
	var vol: float = -4.0 if not is_sprinting else -1.0
	var pitch: float = randf_range(0.92, 1.08)
	play_2d(sound, pos, vol, pitch)

## Play weapon fire sound by weapon name/ID
func play_weapon_fire(weapon_name: String, pos: Vector2) -> void:
	var clean_name := weapon_name.to_lower().replace(" ", "").replace("-", "").replace("_", "")
	var stream: AudioStream = null
	
	for key in _weapon_sfx_cache.keys():
		if clean_name.contains(key):
			var pool: Array = _weapon_sfx_cache[key]
			if not pool.is_empty():
				stream = pool.pick_random()
				break
				
	# Fallback to colt / standard pistol or ak if not matched
	if not stream:
		if _weapon_sfx_cache.has("colt"):
			stream = _weapon_sfx_cache["colt"].pick_random()
		elif _weapon_sfx_cache.has("ak74"):
			stream = _weapon_sfx_cache["ak74"].pick_random()
			
	if stream:
		play_2d(stream, pos, 2.0, randf_range(0.96, 1.04))

## Play empty click sound when firing without ammo
func play_empty_click(pos: Vector2) -> void:
	play_2d(SFX_EMPTY_CLICK, pos, 0.0, randf_range(0.95, 1.05))

## Play melee attack swing / punch sound
func play_melee_attack(pos: Vector2, has_cutting_tool: bool = false) -> void:
	if has_cutting_tool and not SFX_CHOP.is_empty():
		play_2d(SFX_CHOP.pick_random(), pos, 0.0, randf_range(0.9, 1.1))
	else:
		play_2d(SFX_PUNCH_SWIPES.pick_random(), pos, 0.0, randf_range(0.9, 1.1))

## Play weapon reload sound
func play_reload(weapon_identifier: Variant, pos: Vector2) -> void:
	var sfx: AudioStream = SFX_RELOAD_RIFLE
	if typeof(weapon_identifier) == TYPE_BOOL:
		sfx = SFX_RELOAD_RIFLE if weapon_identifier else SFX_RELOAD_PISTOL
	elif typeof(weapon_identifier) == TYPE_STRING:
		var n := (weapon_identifier as String).to_lower()
		if "bow" in n or "crossbow" in n:
			sfx = SFX_RELOAD_BOW
		elif "fnx" in n or "colt" in n:
			sfx = SFX_RELOAD_FNX45
		elif "pistol" in n or "pm" in n or "glock" in n or "amphibia" in n:
			sfx = SFX_RELOAD_PISTOL
		else:
			sfx = SFX_RELOAD_RIFLE
	play_2d(sfx, pos, 0.0, 1.0)

## Play door open or close sound
func play_door(is_open: bool, is_metal: bool, pos: Vector2) -> void:
	var sfx: AudioStream
	if is_metal:
		sfx = SFX_DOOR_OPEN_METAL if is_open else SFX_DOOR_CLOSE_METAL
	else:
		sfx = SFX_DOOR_OPEN if is_open else SFX_DOOR_CLOSE
	play_2d(sfx, pos, 0.0, randf_range(0.95, 1.05))

## Play vehicle trunk open or close sound
func play_car_door(is_open: bool, pos: Vector2) -> void:
	var sfx: AudioStream = SFX_CAR_DOOR_OPEN if is_open else SFX_CAR_DOOR_CLOSE
	play_2d(sfx, pos, 0.0, randf_range(0.95, 1.05))

## Play item pickup sound
func play_item_pickup(is_gear: bool, pos: Vector2) -> void:
	if is_gear:
		play_2d(SFX_GEAR_PICK, pos, 0.0, 1.0)
	else:
		play_2d(SFX_PICK.pick_random(), pos, 0.0, randf_range(0.95, 1.05))

## Play item drop sound
func play_item_drop(is_gear: bool, pos: Vector2) -> void:
	if is_gear:
		play_2d(SFX_GEAR_DROP.pick_random(), pos, 0.0, 1.0)
	else:
		play_2d(SFX_DROP.pick_random(), pos, 0.0, randf_range(0.95, 1.05))

## Play item consume sound
func play_consume(item_category: String, pos: Vector2 = Vector2.ZERO) -> void:
	var sfx: AudioStream = null
	match item_category.to_lower():
		"food_crunchy", "apple":
			sfx = SFX_EAT_CRUNCHY
		"food", "canned", "meat":
			sfx = SFX_EAT_SOFT
		"drink", "soda":
			sfx = SFX_DRINK_SODA
		"water", "canteen":
			sfx = SFX_DRINK_CANTEEN
		"bandage":
			sfx = SFX_BANDAGE
		"vitamins", "tetracycline":
			sfx = SFX_VITAMINS
		_:
			sfx = SFX_EAT_SOFT
	if sfx:
		if pos != Vector2.ZERO:
			play_2d(sfx, pos, 0.0, 1.0)
		else:
			play_ui(sfx, 0.0)

## Play body hit / damage sound
func play_body_hit(pos: Vector2) -> void:
	play_2d(SFX_BODY_HIT.pick_random(), pos, 1.0, randf_range(0.9, 1.1))

func play_crafting() -> void:
	play_ui(SFX_CRAFTING, 0.0)

func play_tear_fabric() -> void:
	play_ui(SFX_TEAR_FABRIC, 0.0)

func play_tentpack() -> void:
	play_ui(SFX_TENTPACK, 0.0)

func play_match_burn(pos: Vector2 = Vector2.ZERO) -> void:
	if pos != Vector2.ZERO:
		play_2d(SFX_MATCH_BURN, pos, 0.0)
	else:
		play_ui(SFX_MATCH_BURN, 0.0)

func play_meat_cook(pos: Vector2 = Vector2.ZERO) -> void:
	if pos != Vector2.ZERO:
		play_2d(SFX_MEAT_COOK, pos, 0.0)
	else:
		play_ui(SFX_MEAT_COOK, 0.0)

# Load all available weapon shot sounds into a convenient dictionary map
func _load_weapon_sounds() -> void:
	var weapon_files = [
		{"key": "ak74", "files": ["ak74_1.ogg", "ak74_2.ogg", "ak74_3.ogg"]},
		{"key": "akm", "files": ["akm_1.ogg", "akm_2.ogg", "akm_3.ogg", "akm_4.ogg", "akm_5.ogg"]},
		{"key": "colt", "files": ["colt_1.ogg", "colt_2.ogg"]},
		{"key": "m4", "files": ["m4_single_1.ogg", "m4_single_2.ogg"]},
		{"key": "mosin", "files": ["mosin_1.ogg", "mosin_2.ogg", "mosin_3.ogg"]},
		{"key": "remington", "files": ["remington_1.ogg", "remington_2.ogg"]},
		{"key": "glock", "files": ["glock19_single_1.ogg", "glock19_single_2.ogg"]},
		{"key": "fnx", "files": ["fnx_1.ogg", "fnx_2.ogg"]},
		{"key": "izh", "files": ["izh_1.ogg", "izh_2.ogg", "izh_3.ogg"]},
		{"key": "mp5", "files": ["mp5k_single_0.ogg", "mp5k_single_1.ogg"]},
		{"key": "ump", "files": ["ump45_single_1.ogg", "ump45_single_2.ogg"]},
		{"key": "sks", "files": ["sks_close_0.ogg", "sks_close_1.ogg"]},
		{"key": "svd", "files": ["svd_single_0.ogg", "svd_single_1.ogg"]},
		{"key": "saiga", "files": ["saiga12.ogg"]},
		{"key": "repeater", "files": ["repeater.ogg"]},
		{"key": "bow", "files": ["bow_1.ogg"]},
		{"key": "sporter", "files": ["sporter_22.ogg"]},
		{"key": "vss", "files": ["vss_shot_3.ogg"]},
		{"key": "magnum", "files": ["magnum_single_1.ogg"]},
		{"key": "mac10", "files": ["mac10_1.ogg", "mac10_2.ogg"]},
	]
	
	for entry in weapon_files:
		var streams: Array[AudioStream] = []
		for f in entry["files"]:
			var p: String = "res://asset/media/weapon/" + str(f)
			if ResourceLoader.exists(p):
				var stream: AudioStream = load(p) as AudioStream
				if stream:
					streams.append(stream)
		if not streams.is_empty():
			_weapon_sfx_cache[entry["key"]] = streams
