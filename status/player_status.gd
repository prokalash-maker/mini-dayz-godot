extends CharacterStatus

signal status_changed
signal bleeding_state_changed
signal sick_state_changed
signal restore_state_changed
signal stamina_changed(current: float, max_val: float)
signal shivering_changed(is_shivering: bool)
signal cough_occurred()


enum {NOT_RESTORING, RESTORING, FAST_RESTORING}


const STATUS_UPDATE_INTERVAL = 1
const BAD_STATUS_HEALTH_DECREASE := 0.3
const MAX_STATUS_VALUE = 100.0
const NORMAL_RESTORE_RATE = 0.46


var restoring := false
var is_sick := false:
	set(value):
		is_sick = value
		sick_state_changed.emit(value)
		EventBus.player_sick_changed.emit(value)

var is_bleeding := false:
	set(value):
		is_bleeding = value
		bleeding_state_changed.emit(value)
		EventBus.player_bleeding_changed.emit(value)

var is_shivering := false:
	set(value):
		is_shivering = value
		shivering_changed.emit(value)
		EventBus.player_shivering_changed.emit(value)

var hunger_decrease_rate := 0.24
var thirst_decrease_rate := 0.24
var health_restore_rate := NORMAL_RESTORE_RATE
var bleed_rate := 0.82
var ambient_cooling_rate := 0.15

var stamina := MAX_STATUS_VALUE:
	set(value):
		stamina = clampf(value, 0.0, max_stamina)
		stamina_changed.emit(stamina, max_stamina)
		EventBus.player_stamina_changed.emit(stamina, max_stamina)

var max_stamina := MAX_STATUS_VALUE
var stamina_drain_rate := 13.5
var stamina_recovery_rate := 15.0

var hunger := MAX_STATUS_VALUE:
	set(value):
		hunger = clamp(value, 0, MAX_STATUS_VALUE)
		EventBus.player_hunger_changed.emit(hunger, MAX_STATUS_VALUE)

var thirst := MAX_STATUS_VALUE:
	set(value):
		thirst = clamp(value, 0, MAX_STATUS_VALUE)
		EventBus.player_thirst_changed.emit(thirst, MAX_STATUS_VALUE)

var temperature := MAX_STATUS_VALUE:
	set(value):
		temperature = clamp(value, 0, MAX_STATUS_VALUE)
		EventBus.player_temperature_changed.emit(temperature, MAX_STATUS_VALUE)

var cough_timer: float = 12.0
var restore_timer := Timer.new()
var _player_ref: WeakRef = null


func _ready():
	super._ready()
	speed = 95
	EventBus.player_spawned.connect(_on_player_spawned)
	restore_timer.one_shot = true
	restore_timer.timeout.connect(func() -> void:
		restoring = false
		health_restore_rate = NORMAL_RESTORE_RATE
	)
	add_child(restore_timer)
	
	var timer = Timer.new()
	timer.wait_time = STATUS_UPDATE_INTERVAL
	timer.timeout.connect(func() -> void:
		if has_node("/root/GameState") and GameState.current_state != GameState.MatchState.PLAYING:
			return
		update_status()
		status_changed.emit()
	)
	add_child(timer)
	timer.start()

func _exit_tree() -> void:
	if EventBus.player_spawned.is_connected(_on_player_spawned):
		EventBus.player_spawned.disconnect(_on_player_spawned)

func _on_player_spawned(p: CharacterBody2D) -> void:
	_player_ref = weakref(p) if is_instance_valid(p) else null

func _get_player_node() -> Node2D:
	if _player_ref != null:
		var p: Object = _player_ref.get_ref()
		if is_instance_valid(p) and p is Node2D:
			return p as Node2D
	var tree := get_tree()
	if tree:
		var found: Node = tree.get_first_node_in_group("player")
		if is_instance_valid(found) and found is Node2D:
			_player_ref = weakref(found)
			return found as Node2D
	return null

func reset() -> void:
	speed = 95
	health = max_health
	hunger = MAX_STATUS_VALUE
	thirst = MAX_STATUS_VALUE
	temperature = MAX_STATUS_VALUE
	stamina = MAX_STATUS_VALUE
	is_sick = false
	is_bleeding = false
	is_shivering = false
	restoring = false
	health_restore_rate = NORMAL_RESTORE_RATE
	if is_instance_valid(restore_timer) and not restore_timer.is_stopped():
		restore_timer.stop()
	if has_node("/root/PerkManager"):
		PerkManager.reset()
	status_changed.emit()

func update_status() -> void:
	var h_rate := hunger_decrease_rate
	var t_rate := thirst_decrease_rate
	if has_node("/root/PerkManager"):
		if PerkManager.has_perk("hamster"):
			h_rate *= 0.8
		if PerkManager.has_perk("camel"):
			t_rate *= 0.8
	hunger -= h_rate * STATUS_UPDATE_INTERVAL
	thirst -= t_rate * STATUS_UPDATE_INTERVAL

	# Ambient cooling / temperature regulation
	var cooling := ambient_cooling_rate
	var player_node: Node2D = _get_player_node()
	var is_sheltered := false
	if is_instance_valid(player_node) and "is_sheltered" in player_node:
		is_sheltered = bool(player_node.is_sheltered)
	
	if is_sheltered:
		# Slowly warm up towards 100 indoors
		temperature += 0.8 * STATUS_UPDATE_INTERVAL
	else:
		# Outdoors ambient cooling
		if has_node("/root/GameState"):
			var hour: int = int(fmod(GameState.time_survived / 60.0, 24.0))
			if hour >= 21 or hour <= 5:
				cooling += 0.20 # Colder at night
		if is_instance_valid(SurvivalSystem.instance) and SurvivalSystem.instance.weather_cold_penalty > 0.0:
			cooling += SurvivalSystem.instance.weather_cold_penalty * 0.02
		var warmth: float = float(player_node.get("warmth_bonus")) if (is_instance_valid(player_node) and player_node.get("warmth_bonus") != null) else 0.0
		cooling = maxf(0.02, cooling * (1.0 - clampf(warmth / 100.0, 0.0, 0.85)))
		if has_node("/root/PerkManager") and PerkManager.has_perk("frostborn"):
			cooling *= 0.50
		temperature -= cooling * STATUS_UPDATE_INTERVAL

	# Shivering debuff (< 25.0)
	var should_shiver := temperature < 25.0
	if is_shivering != should_shiver:
		is_shivering = should_shiver
	
	# Speed penalty: shivering drops base speed to 76 (20% penalty); thirst == 0 drops by 15%
	var base_spd := 95.0
	if is_shivering:
		base_spd *= 0.80
	if thirst <= 0.0:
		base_spd *= 0.85
	speed = int(base_spd)

	# Health decrease from bad statuses
	var sick_dmg: float = 0.15 if is_sick else 0.0
	var bleed_dmg: float = bleed_rate if is_bleeding else 0.0
	if has_node("/root/PerkManager") and PerkManager.has_perk("red_plus"):
		bleed_dmg *= 0.5
		sick_dmg *= 0.5
	var decrease := BAD_STATUS_HEALTH_DECREASE * (int(hunger == 0) + int(thirst == 0) + int(temperature == 0)) \
		+ bleed_dmg + sick_dmg
	health -= decrease * STATUS_UPDATE_INTERVAL
	EventBus.player_health_changed.emit(health, max_health)

	try_restore()
	if is_sick and is_good_status():
		is_sick = false

	# Coughing mechanics when infected / sick
	if is_sick:
		cough_timer -= STATUS_UPDATE_INTERVAL
		if cough_timer <= 0.0:
			cough_timer = randf_range(10.0, 18.0)
			trigger_cough()

func trigger_cough() -> void:
	cough_occurred.emit()
	var player_node: Node2D = _get_player_node()
	var p_pos := player_node.global_position if is_instance_valid(player_node) else Vector2.ZERO
	EventBus.player_cough_occurred.emit(p_pos)
	if p_pos != Vector2.ZERO:
		EventBus.noise_emitted.emit(p_pos, 350.0, "cough")

func try_restore() -> void:
	if restoring or is_health():
		health += health_restore_rate * STATUS_UPDATE_INTERVAL
		restore_state_changed.emit(RESTORING if health_restore_rate <= NORMAL_RESTORE_RATE else FAST_RESTORING)
	else:
		restore_state_changed.emit(NOT_RESTORING)

func to_restore(rate: float, time: float) -> void:
	if rate > health_restore_rate:
		health_restore_rate = rate
	if not restore_timer.is_stopped():
		restore_timer.stop()
	restoring = true
	restore_timer.start(time)

func is_health() -> bool:
	return hunger >= 50 and thirst >= 50 and temperature >= 50 and not (is_bleeding or is_sick)

func is_good_status() -> bool:
	return hunger >= 75 and thirst >= 75 and temperature >= 75
