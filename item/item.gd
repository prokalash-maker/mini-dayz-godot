extends Sprite2D

class_name Item


var global_id: int = -1

@export
var resource: ItemResource: get = get_resource, set = set_resource


func _ready():
	if is_instance_valid(resource) and "texture" in resource:
		texture = resource.texture
	update_ground_visual()
	z_index = 0
	var ia := get_node_or_null("InteractionArea")
	if is_instance_valid(ia):
		ia.owner = self
		ia.set_meta("item", self)

func update_ground_visual() -> void:
	if not is_instance_valid(resource) or not ("texture" in resource):
		return
	texture = resource.texture
	if self is MainWeapon:
		hframes = DurabilityItem.SPRITE_HFRAMES
		vframes = MainWeapon.MAIN_WEAPON_VFRAMES
		frame = DurabilityItem.SPRITE_INIT_FRAME
	elif self is Pistol:
		hframes = DurabilityItem.SPRITE_HFRAMES
		vframes = Pistol.PISTOL_VFRAMES
		frame = Pistol.PISTOL_INIT_FRAME
	elif self is MeleeWeapon:
		hframes = DurabilityItem.SPRITE_HFRAMES
		vframes = DurabilityItem.MELEE_WEAPON_VFRAMES
		frame = DurabilityItem.SPRITE_INIT_FRAME
	elif self is Gear:
		hframes = DurabilityItem.SPRITE_HFRAMES
		vframes = Gear.GEAR_VFRAMES
		frame = DurabilityItem.SPRITE_INIT_FRAME
	else:
		hframes = 1
		vframes = 1
		frame = 0

func get_resource():
	return resource

func set_resource(res: ItemResource):
	resource = res
	if is_instance_valid(resource) and "texture" in resource:
		texture = resource.texture

func is_equipment() -> bool:
	return false

func get_item_id() -> int:
	if global_id >= 0:
		return global_id
	if resource and "id" in resource:
		return resource.id
	return -1

func get_item_name() -> StringName:
	return resource.item_name

static func assert_id_exists(id: int, table: Dictionary) -> void:
	assert(table.has(id), '不存在物品资源ID %s' % id)
