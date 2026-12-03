extends Node

class_name SurvivalSystem

## SurvivalSystem: Core coordinator for survival simulation in Mini DayZ.
## Manages hunger, thirst, temperature, hypothermia, stamina, bleeding, disease/infection,
## natural regeneration, medical item use, and environmental weather/day-night status decay.

static var instance: SurvivalSystem

const MAX_STAMINA := 100.0
const STAMINA_DRAIN_SPRINT := 18.0
const STAMINA_RECOVERY_RATE := 22.0
const STAMINA_MIN_SPRINT_THRESHOLD := 20.0

var stamina: float:
	get:
		return PlayerStatus.stamina if PlayerStatus else 100.0
	set(v):
		if PlayerStatus:
			PlayerStatus.stamina = v
var can_sprint: bool:
	get:
		return (PlayerStatus.stamina > 4.0) if PlayerStatus else true

var is_night_time: bool = false
var weather_cold_penalty: float = 0.0

func _enter_tree() -> void:
	instance = self

func _ready() -> void:
	EventBus.day_phase_changed.connect(_on_day_phase_changed)
	EventBus.weather_changed.connect(_on_weather_changed)

func _exit_tree() -> void:
	if EventBus.day_phase_changed.is_connected(_on_day_phase_changed):
		EventBus.day_phase_changed.disconnect(_on_day_phase_changed)
	if EventBus.weather_changed.is_connected(_on_weather_changed):
		EventBus.weather_changed.disconnect(_on_weather_changed)

func _on_day_phase_changed(is_night: bool) -> void:
	is_night_time = is_night

func _on_weather_changed(weather_name: String, intensity: float) -> void:
	if weather_name == "rain" or weather_name == "storm":
		weather_cold_penalty = intensity * 15.0
	else:
		weather_cold_penalty = 0.0

## Affliction triggers
func on_player_hit_by_zombie(_damage: float) -> void:
	if not PlayerStatus:
		return
	# 20% chance bleeding
	if randf() < 0.20:
		PlayerStatus.is_bleeding = true
	# 10% chance infection
	if randf() < 0.10:
		PlayerStatus.is_sick = true

func on_player_hit_by_animal(_damage: float) -> void:
	if not PlayerStatus:
		return
	# 25% chance bleeding from animal bite
	if randf() < 0.25:
		PlayerStatus.is_bleeding = true

## Medical & Consumable item usage
func use_item(item: Item, _user: CharacterBody2D = null) -> Dictionary:
	if not is_instance_valid(item) or not PlayerStatus:
		return {"success": false, "reason": "invalid"}
		
	var item_id := item.get_item_id()
	
	# 1. Bandage (id 23) or Rag (id 22)
	if item_id == 23 or item_id == 22:
		var was_bleeding := PlayerStatus.is_bleeding
		PlayerStatus.is_bleeding = false
		PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + (5.0 if item_id == 23 else 2.0))
		_consume_item(item)
		EventBus.item_used.emit({"id": item_id, "name": item.name, "action": "bandage"})
		return {"success": true, "effect": "stopped_bleeding", "was_bleeding": was_bleeding}
		
	# 2. Tetracycline (id 25) - cures infection
	if item_id == 25:
		var was_sick := PlayerStatus.is_sick
		PlayerStatus.is_sick = false
		_consume_item(item)
		EventBus.item_used.emit({"id": item_id, "name": item.name, "action": "tetracycline"})
		return {"success": true, "effect": "cured_sickness", "was_sick": was_sick}
		
	# 3. Vitamins (id 24) - boosts immune system and health
	if item_id == 24:
		PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + 10.0)
		PlayerStatus.temperature = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.temperature + 15.0)
		_consume_item(item)
		EventBus.item_used.emit({"id": item_id, "name": item.name, "action": "vitamins"})
		return {"success": true, "effect": "vitamins"}
		
	# 4. Morphine (id 26) - painkiller
	if item_id == 26:
		PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + 20.0)
		_consume_item(item)
		EventBus.item_used.emit({"id": item_id, "name": item.name, "action": "morphine"})
		return {"success": true, "effect": "morphine"}
		
	# 5. Blood Bag (id 81) - restores 70+ HP
	if item_id == 81:
		PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + 70.0)
		PlayerStatus.thirst = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.thirst + 10.0)
		_consume_item(item)
		EventBus.item_used.emit({"id": item_id, "name": item.name, "action": "blood_bag"})
		return {"success": true, "effect": "blood_transfusion"}
		
	# 6. Saline Bag (id 80) - restores 40 HP
	if item_id == 80:
		PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + 40.0)
		PlayerStatus.thirst = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.thirst + 25.0)
		_consume_item(item)
		EventBus.item_used.emit({"id": item_id, "name": item.name, "action": "saline_bag"})
		return {"success": true, "effect": "saline_injection"}
		
	# 7. Heat Pack (id 84) - restores temperature
	if item_id == 84:
		PlayerStatus.temperature = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.temperature + 50.0)
		_consume_item(item)
		EventBus.item_used.emit({"id": item_id, "name": item.name, "action": "heat_pack"})
		return {"success": true, "effect": "heat_pack"}
		
	# 8. Food & Drinks (StatusItemResource)
	if item.get_resource() is StatusItemResource:
		var res: StatusItemResource = item.get_resource() as StatusItemResource
		PlayerStatus.health = minf(PlayerStatus.max_health, PlayerStatus.health + res.health)
		PlayerStatus.hunger = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.hunger + res.hunger)
		PlayerStatus.thirst = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.thirst + res.drink)
		PlayerStatus.temperature = minf(PlayerStatus.MAX_STATUS_VALUE, PlayerStatus.temperature + res.heat)
		
		# Raw meat food poisoning check (id 70 raw steak, id 68 rabbit meat)
		if item_id == 70 or item_id == 68:
			if randf() < 0.40:
				PlayerStatus.is_sick = true
				
		_consume_item(item)
		EventBus.item_used.emit({"id": item_id, "name": item.name, "action": "consume"})
		return {"success": true, "effect": "consumed"}
		
	return {"success": false, "reason": "unusable_item"}

func _consume_item(item: Item) -> void:
	if item is NumberItem and item.resource and item.resource.stackable and item.number > 1:
		item.number -= 1
		return
	var players := get_tree().get_nodes_in_group("player")
	for p in players:
		if is_instance_valid(p) and "inventory" in p and is_instance_valid(p.inventory):
			for gear in p.inventory.equipment_slots:
				if is_instance_valid(gear) and gear is Gear:
					var idx: int = gear.slots.find(item)
					if idx != -1:
						gear.slots[idx] = null
	item.queue_free()
