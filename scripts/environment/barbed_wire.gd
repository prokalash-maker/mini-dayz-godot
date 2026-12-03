extends Node2D

class_name BarbedWireEntity

## BarbedWireEntity: Defensive fortification deployed by player.
## Slows zombies/enemies down by 65% and deals 15 damage per second.
## Helps defend bases, tents, and choke points.

@export var max_health: float = 120.0
@export var damage_per_sec: float = 15.0

var current_health: float = 120.0
var _victims_inside: Array[Node2D] = []
var _dmg_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var area: Area2D = $Area2D

func _ready() -> void:
	add_to_group("barricades")
	current_health = max_health
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	if _victims_inside.is_empty():
		return
	
	_dmg_timer -= delta
	var deal_dmg: bool = false
	if _dmg_timer <= 0.0:
		_dmg_timer = 0.5
		deal_dmg = true
		
	for i in range(_victims_inside.size() - 1, -1, -1):
		var v: Node2D = _victims_inside[i]
		if not is_instance_valid(v):
			_victims_inside.remove_at(i)
			continue
		if "external_slow_multiplier" in v:
			v.set("external_slow_multiplier", 0.35)
		elif "velocity" in v:
			v.velocity *= 0.35
		if deal_dmg:
			if v.has_method("take_damage"):
				v.take_damage(damage_per_sec * 0.5, self)
			current_health -= 2.0
			if current_health <= 0.0:
				for rem in _victims_inside:
					if is_instance_valid(rem) and "external_slow_multiplier" in rem:
						rem.set("external_slow_multiplier", 1.0)
				queue_free()
				return

func _on_body_entered(body: Node2D) -> void:
	if body == self:
		return
	if body.is_in_group("ai") or body.is_in_group("zombies") or body.is_in_group("animals") or body.is_in_group("player"):
		if not _victims_inside.has(body):
			_victims_inside.append(body)
		if "external_slow_multiplier" in body:
			body.set("external_slow_multiplier", 0.35)

func _on_body_exited(body: Node2D) -> void:
	_victims_inside.erase(body)
	if is_instance_valid(body) and "external_slow_multiplier" in body:
		body.set("external_slow_multiplier", 1.0)
