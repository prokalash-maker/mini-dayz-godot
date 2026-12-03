extends Node2D

class_name Building

# 向 Door 发射的信号
signal transparency_changed

# Precomputed pixel-perfect bounds (excluding transparent margins) for all building textures
const KNOWN_USED_RECTS: Dictionary = {
	"b_car_bus-sheet0.png": Rect2(1, 1, 204, 93),
	"b_castle-sheet0.png": Rect2(0, 0, 392, 284),
	"b_church-sheet0.png": Rect2(1, 1, 294, 530),
	"b_city_house_1-sheet0.png": Rect2(1, 1, 227, 288),
	"b_city_house_2-sheet0.png": Rect2(1, 1, 227, 288),
	"b_city_house_3-sheet0.png": Rect2(0, 0, 302, 288),
	"b_city_house_4-sheet0.png": Rect2(1, 1, 227, 288),
	"b_dot-sheet0.png": Rect2(0, 0, 87, 96),
	"b_fire_station-sheet0.png": Rect2(1, 1, 543, 285),
	"b_garage_blue-sheet0.png": Rect2(1, 1, 121, 108),
	"b_garage_brown-sheet0.png": Rect2(1, 1, 121, 108),
	"b_garage_green-sheet0.png": Rect2(1, 1, 121, 108),
	"b_gas_station-sheet0.png": Rect2(0, 0, 81, 107),
	"b_gas_station_fueling-sheet0.png": Rect2(1, 1, 282, 110),
	"b_gunshop-sheet0.png": Rect2(0, 0, 207, 127),
	"b_hospital-sheet0.png": Rect2(0, 1, 510, 402),
	"b_hostel-sheet0.png": Rect2(1, 1, 168, 153),
	"b_hunter_shelter-sheet0.png": Rect2(1, 1, 74, 66),
	"b_military_barrack-sheet0.png": Rect2(1, 1, 280, 141),
	"b_military_barrack2-sheet0.png": Rect2(1, 1, 145, 166),
	"b_military_shtab-sheet0.png": Rect2(1, 1, 351, 195),
	"b_militay_tent-sheet0.png": Rect2(1, 1, 136, 89),
	"b_militay_tent_east-sheet0.png": Rect2(0, 0, 151, 106),
	"b_piano_house-sheet0.png": Rect2(1, 1, 246, 234),
	"b_police_station-sheet0.png": Rect2(0, 0, 203, 223),
	"b_red_brick-sheet0.png": Rect2(1, 1, 334, 232),
	"b_school-sheet0.png": Rect2(1, 1, 574, 328),
	"b_shed-sheet0.png": Rect2(1, 1, 245, 132),
	"b_small_shed-sheet0.png": Rect2(0, 0, 99, 184),
	"b_supermarket-sheet0.png": Rect2(1, 1, 273, 159),
	"b_village_brown-sheet0.png": Rect2(1, 1, 170, 154),
	"b_village_green-sheet0.png": Rect2(1, 1, 135, 132),
	"b_village_red-sheet0.png": Rect2(1, 1, 173, 153),
	"b_village_red2-sheet0.png": Rect2(0, 0, 226, 176),
	"b_village_yard-sheet0.png": Rect2(1, 1, 212, 141),
	"b_village_yellow-sheet0.png": Rect2(1, 1, 185, 118),
}

var global_visiable_rect: Rect2
@export
var building_sprites: Array[NodePath]

var _behind_area: Area2D = null
var _roof_rect: Rect2 = Rect2()
var _player_ref: Node2D = null
var _player_inside: bool = false
var _occluded_entities: Array[Node2D] = []
var _interior_entities: Array[Node2D] = []


func _ready():
	y_sort_enabled = true
	set_process(false)
	
	# Ensure the roof starts 100% opaque (inside is hidden when player is outside)
	change_transparency(1.0, true)
	_calculate_roof_rect()
	_setup_behind_area()
	
	if is_instance_valid(%InteriorArea):
		%InteriorArea.collision_layer = 0
		%InteriorArea.collision_mask = 1 | 2 | 4 | 8
		
		%InteriorArea.body_entered.connect(_on_interior_entered)
		%InteriorArea.body_exited.connect(_on_interior_exited)

func _exit_tree() -> void:
	if is_instance_valid(_player_ref):
		if _player_ref.has_method("set_building_occluded"):
			_player_ref.set_building_occluded(self, false)
		elif _player_ref.has_method("set_behind_building"):
			_player_ref.set_behind_building(false)
	_player_ref = null
	_occluded_entities.clear()
	_interior_entities.clear()

func _process(_delta: float) -> void:
	if _occluded_entities.is_empty() and _interior_entities.is_empty():
		set_process(false)
		return
	var had_change := false
	var valid_occ: Array[Node2D] = []
	for e in _occluded_entities:
		if is_instance_valid(e) and not e.is_queued_for_deletion() and not (e.get("is_dead") == true):
			valid_occ.append(e)
		else:
			had_change = true
	var valid_int: Array[Node2D] = []
	for e in _interior_entities:
		if is_instance_valid(e) and not e.is_queued_for_deletion() and not (e.get("is_dead") == true):
			valid_int.append(e)
		else:
			had_change = true
	if had_change:
		_occluded_entities = valid_occ
		_interior_entities = valid_int
		_update_transparency()

func _on_interior_entered(body: Node2D) -> void:
	if not is_instance_valid(body):
		return
	if not (body is CharacterBody2D or body.is_in_group("player") or body.is_in_group("ai")):
		return
	if not _interior_entities.has(body):
		_interior_entities.append(body)
	if body.is_in_group("player"):
		_player_ref = body
		_player_inside = true
		if "is_sheltered" in body:
			body.is_sheltered = true
		if body.has_method("set_building_occluded"):
			body.set_building_occluded(self, false)
		elif body.has_method("set_behind_building"):
			body.set_behind_building(false)
	set_process(true)
	_update_transparency()

func _on_interior_exited(body: Node2D) -> void:
	if not is_instance_valid(body):
		return
	_interior_entities.erase(body)
	if body.is_in_group("player"):
		_player_inside = false
		if "is_sheltered" in body:
			body.is_sheltered = false
	_update_transparency()

func _update_transparency() -> void:
	_occluded_entities = _occluded_entities.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion() and not (e.get("is_dead") == true))
	_interior_entities = _interior_entities.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion() and not (e.get("is_dead") == true))

	if _player_inside:
		change_transparency(0.0, true)
		transparency_changed.emit(0.0)
	elif not _interior_entities.is_empty() or not _occluded_entities.is_empty():
		change_transparency(0.35, true)
		transparency_changed.emit(1.0)
	else:
		change_transparency(1.0, true)
		transparency_changed.emit(1.0)

func _calculate_roof_rect() -> void:
	var outs := get_node_or_null("%Outside") as Sprite2D
	if not is_instance_valid(outs) or not is_instance_valid(outs.texture):
		return
	
	var tex_file := outs.texture.resource_path.get_file()
	var used: Rect2
	if KNOWN_USED_RECTS.has(tex_file):
		used = KNOWN_USED_RECTS[tex_file]
	else:
		var img := outs.texture.get_image()
		if is_instance_valid(img):
			var ur := img.get_used_rect()
			used = Rect2(ur.position.x, ur.position.y, ur.size.x, ur.size.y)
		else:
			used = Rect2(Vector2.ZERO, outs.texture.get_size())
	
	var left := outs.position.x + outs.offset.x + used.position.x
	var top := outs.position.y + outs.offset.y + used.position.y
	var w := used.size.x
	var h := used.size.y
	
	# Horizontal inset of 6px guarantees that walking along the exterior left or right wall
	# never triggers occlusion silhouette.
	var inset_x := 6.0
	# Facade base is around y = 0 or -1; roof occlusion zone ends 16px above the front base.
	var roof_bottom := top + h - 16.0
	
	_roof_rect = Rect2(
		left + inset_x,
		top,
		maxf(10.0, w - inset_x * 2.0),
		maxf(10.0, roof_bottom - top)
	)

func _setup_behind_area() -> void:
	if _roof_rect.size.x <= 0 or _roof_rect.size.y <= 0:
		return
	
	_behind_area = Area2D.new()
	_behind_area.name = "BehindRoofArea"
	_behind_area.collision_layer = 0
	_behind_area.collision_mask = 1 | 2 | 4 | 8
	
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _roof_rect.size
	col.shape = rect
	col.position = _roof_rect.position + _roof_rect.size * 0.5
	
	_behind_area.add_child(col)
	add_child(_behind_area)
	
	_behind_area.body_entered.connect(_on_behind_entered)
	_behind_area.body_exited.connect(_on_behind_exited)

func _on_behind_entered(body: Node2D) -> void:
	if not is_instance_valid(body):
		return
	if not (body is CharacterBody2D or body.is_in_group("player") or body.is_in_group("ai")):
		return
	if not _occluded_entities.has(body):
		_occluded_entities.append(body)
	if body.is_in_group("player"):
		_player_ref = body
		if not ("is_sheltered" in body and body.is_sheltered):
			if body.has_method("set_building_occluded"):
				body.set_building_occluded(self, true)
			elif body.has_method("set_behind_building"):
				body.set_behind_building(true)
	set_process(true)
	_update_transparency()

func _on_behind_exited(body: Node2D) -> void:
	if not is_instance_valid(body):
		return
	_occluded_entities.erase(body)
	if body.is_in_group("player"):
		if body.has_method("set_building_occluded"):
			body.set_building_occluded(self, false)
		elif body.has_method("set_behind_building"):
			body.set_behind_building(false)
	_update_transparency()

func change_transparency(value: float, only_outside: bool = false) -> void:
	if only_outside:
		for name in building_sprites:
			var sprite := get_node_or_null(name) as Sprite2D
			if is_instance_valid(sprite):
				sprite.self_modulate.a = value if sprite == %Outside else 1.0
		return
	
	for name in building_sprites:
		var sprite := get_node_or_null(name) as Sprite2D
		if is_instance_valid(sprite):
			sprite.self_modulate.a = value
	
	
