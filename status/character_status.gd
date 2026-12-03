extends Node

class_name CharacterStatus


signal died


@export
var speed: int
@export
var max_health := 100
var _dead_emitted: bool = false
var health: float: 
	set(value):
		health = clamp(value, 0, max_health)
		if health > 0.0:
			_dead_emitted = false
		elif not _dead_emitted:
			_dead_emitted = true
			died.emit()

func _ready():
	health = max_health
