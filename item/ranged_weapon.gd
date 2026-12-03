extends DurabilityItem

class_name RangedWeapon


var spread: int
var round: NumberItem
var is_jammed: bool = false

var scope: Item = null
var silencer: Item = null
var attachment: Item = null


func _ready():
	hframes = SPRITE_HFRAMES
	texture = resource.texture

func _exit_tree() -> void:
	# Clean up owned unparented child Item nodes when weapon itself is freed
	if is_instance_valid(round) and not round.is_inside_tree():
		round.queue_free()
		round = null
	if is_instance_valid(scope) and not scope.is_inside_tree():
		scope.queue_free()
		scope = null
	if is_instance_valid(silencer) and not silencer.is_inside_tree():
		silencer.queue_free()
		silencer = null
	if is_instance_valid(attachment) and not attachment.is_inside_tree():
		attachment.queue_free()
		attachment = null

func is_equipment() -> bool:
	return true

func get_resource() -> RangedWeaponResource:
	return resource

func get_round_count() -> int:
	return round.number if is_instance_valid(round) else 0

func get_max_round_count() -> int:
	var res := get_resource()
	return res.mag_size if is_instance_valid(res) else 0

func reload(ammo: NumberItem) -> void:
	var number_can_reload := min(ammo.number, get_resource().mag_size - get_round_count()) as int
	if is_instance_valid(round):
		round.number += number_can_reload
	else:
		round = ammo.duplicate()
		round.number = number_can_reload
	ammo.number -= number_can_reload

func eject() -> NumberItem:
	var ammo = round
	round = null
	return ammo

func is_silenced() -> bool:
	if is_instance_valid(silencer):
		return true
	var id := get_item_id()
	return id == 189 or id == 196 # VSS or PB pistol

func attach_scope(item: Item) -> bool:
	if is_instance_valid(scope):
		return false
	scope = item
	return true

func detach_scope() -> Item:
	var s = scope
	scope = null
	return s

func attach_silencer(item: Item) -> bool:
	if is_instance_valid(silencer):
		return false
	silencer = item
	return true

func detach_silencer() -> Item:
	var s = silencer
	silencer = null
	return s

func attach_attachment(item: Item) -> bool:
	if is_instance_valid(attachment):
		return false
	attachment = item
	return true

func detach_attachment() -> Item:
	var a = attachment
	attachment = null
	return a
