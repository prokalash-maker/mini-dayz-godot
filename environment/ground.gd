extends Node2D

@onready var ground_layer := %GroundLayer
@onready var water_layer := $WaterLayer
@onready var decoration_layer := %DecorationLayer

@export var map_seed: int = 0
@export var auto_render_decoration := true

@export_group("Location Templates")
@export var village_templates: SlotPool
@export var city_templates: SlotPool
@export var military_templates: SlotPool
@export var hospital_templates: SlotPool
@export var fire_station_templates: SlotPool
@export var secret_templates: SlotPool

@export_group("Decoration Scattering")
@export_range(0.0, 100.0, 0.1, "suffix:%")
var village_scattering: float = 20.0
@export_range(0.0, 100.0, 0.1, "suffix:%")
var city_scattering: float = 20.0
@export_range(0.0, 100.0, 0.1, "suffix:%")
var military_scattering: float = 20.0
@export_range(0.0, 100.0, 0.1, "suffix:%")
var hospital_scattering: float = 20.0
@export_range(0.0, 100.0, 0.1, "suffix:%")
var firestation_scattering: float = 20.0
@export_range(0.0, 100.0, 0.1, "suffix:%")
var grass_scattering: float = 20.0
@export_range(0.0, 100.0, 0.1, "suffix:%")
var water_edge_scattering: float = 20.0
@export_range(0.0, 100.0, 0.1, "suffix:%")
var road_debris_scattering: float = 20.0

const BLOCK_SIZE_IN_TILE := 17
const MAP_SIZE_IN_BLOCKS := 28
const WATER_CHANCE_DENOMINATOR := 9
const WATER_PATTERN_ID := 1
const WATER_PATTERN_OFFSET := Vector2i(2, 2)

# 476
const TOTAL_MAP_SIZE := BLOCK_SIZE_IN_TILE * MAP_SIZE_IN_BLOCKS
const TILE_PX := 60

# 1020
const BLOCK_PX := BLOCK_SIZE_IN_TILE * TILE_PX
const ROAD_WIDTH := 4
const DECO_TILE_PX := 30

## 34
const DECO_BLOCK_SIZE := BLOCK_PX / DECO_TILE_PX

## 2
const DECO_TILES_PER_GROUND_TILE := TILE_PX / DECO_TILE_PX


## 7
const ROAD_START_IN_BLOCK := BLOCK_SIZE_IN_TILE / 2 - 1

# 11
const ROAD_END_IN_BLOCK := ROAD_START_IN_BLOCK + ROAD_WIDTH

const LOCATION_ARMS := {
	Vector2i(0, -1): Rect2i(ROAD_START_IN_BLOCK, 0, ROAD_WIDTH, ROAD_END_IN_BLOCK),
	Vector2i(0, 1): Rect2i(ROAD_START_IN_BLOCK, ROAD_START_IN_BLOCK, ROAD_WIDTH, BLOCK_SIZE_IN_TILE - ROAD_START_IN_BLOCK),
	Vector2i(-1, 0): Rect2i(0, ROAD_START_IN_BLOCK, ROAD_END_IN_BLOCK, ROAD_WIDTH),
	Vector2i(1, 0): Rect2i(ROAD_START_IN_BLOCK, ROAD_START_IN_BLOCK, BLOCK_SIZE_IN_TILE - ROAD_START_IN_BLOCK, ROAD_WIDTH),
}

## 14
const DECO_ROAD_START := ROAD_START_IN_BLOCK * DECO_TILES_PER_GROUND_TILE

## 22
const DECO_ROAD_END := ROAD_END_IN_BLOCK * DECO_TILES_PER_GROUND_TILE

# atlas source id
const DECO_SRC_GRASS := 0
const DECO_SRC_ROAD := 1
const DECO_SRC_VILLAGE := 2
const DECO_SRC_CITY := 3
const DECO_SRC_MILITARY := 4
const DECO_SRC_WATER_EDGE := 5

enum BlockType {
	EMPTY,
	VILLAGE,
	CITY,
	MILITARY,
	HOSPITAL,
	FIRESTATION,
	ROAD_H,
	ROAD_V,
	ROAD_CROSS,
	ROAD_H_UP,
	ROAD_H_DOWN,
	ROAD_V_LEFT,
	ROAD_V_RIGHT,
	SECRET,
	WATER,
	BOAT_EXTRACTION,
}

const LOCATION_TYPES := [
	BlockType.VILLAGE, BlockType.CITY, BlockType.MILITARY,
	BlockType.HOSPITAL, BlockType.FIRESTATION,
]

const ROAD_TYPES := [
	BlockType.ROAD_H,
	BlockType.ROAD_V,
	BlockType.ROAD_CROSS,
	BlockType.ROAD_H_UP,
	BlockType.ROAD_H_DOWN,
	BlockType.ROAD_V_LEFT,
	BlockType.ROAD_V_RIGHT,
]

const ROAD_CONNECT_TYPES := [
	BlockType.VILLAGE, BlockType.CITY, BlockType.HOSPITAL, BlockType.FIRESTATION, BlockType.MILITARY
]

# Combined 28x28 world: All-Islands location pools
const LEVEL_LOCATION_COUNTS := {
	0: {"village": 22, "city": 12, "military": 6, "hospital": 4, "firestation": 4, "secret": 4, "gas": 4},
	1: {"village": 18, "city": 14, "military": 8, "hospital": 4, "firestation": 4, "secret": 4, "gas": 5},
	2: {"village": 14, "city": 16, "military": 10, "hospital": 5, "firestation": 5, "secret": 5, "gas": 5},
	3: {"village": 10, "city": 18, "military": 12, "hospital": 6, "firestation": 6, "secret": 6, "gas": 6},
}

const PINE_TREES := [
	preload("res://environment/objects/tree_pine_1.tscn"),
	preload("res://environment/objects/tree_pine_2.tscn")
]
const LEAF_TREES := [
	preload("res://environment/objects/tree_leaves_1.tscn"),
	preload("res://environment/objects/tree_leaves_2.tscn"),
	preload("res://environment/objects/tree_leaves_3.tscn"),
	preload("res://environment/objects/tree_leaves_4.tscn")
]
const DEER_STAND_SCENE := preload("res://environment/objects/deer_stand.tscn")
const BERRY_BUSH_SCENE := preload("res://environment/objects/berry_bush.tscn")
const BOAT_SCENE := preload("res://environment/objects/extraction_boat.tscn")

var current_level := 0
var grid: Array[Array] = []

# [{ block:Vector2i, type:BlockType, hotspot:Vector2 }]
var locations: Array[Dictionary] = []

var towns: Array[Vector2i] = []
var roads: Array[Array] = []
var gas_station_count := 0
var rng: RandomNumberGenerator
var extraction_boat_pos: Vector2 = Vector2.ZERO

# 实例化出的地块节点的容器（render_locations 创建/重建）
var locations_root: Node2D

func _template_registry() -> Dictionary:
	var v_pool = village_templates if village_templates else preload("res://environment/location_template/pool/templates_village.tres")
	var c_pool = city_templates if city_templates else preload("res://environment/location_template/pool/templates_city.tres")
	var m_pool = military_templates if military_templates else preload("res://environment/location_template/pool/templates_military.tres")
	var h_pool = hospital_templates if hospital_templates else preload("res://environment/location_template/pool/templates_hospital.tres")
	var f_pool = fire_station_templates if fire_station_templates else preload("res://environment/location_template/pool/templates_firestation.tres")
	var s_pool = secret_templates if secret_templates else preload("res://environment/location_template/pool/templates_secret.tres")
	return {
		BlockType.VILLAGE: v_pool,
		BlockType.CITY: c_pool,
		BlockType.MILITARY: m_pool,
		BlockType.HOSPITAL: h_pool,
		BlockType.FIRESTATION: f_pool,
		BlockType.SECRET: s_pool,
	}


func _ready():
	# Ensure background terrain tile layers are rendered beneath all entities
	if is_instance_valid(ground_layer):
		ground_layer.z_index = -10
		ground_layer.z_as_relative = false
	var sand_layer = get_node_or_null("SandLayer")
	if is_instance_valid(sand_layer):
		sand_layer.z_index = -9
		sand_layer.z_as_relative = false
	if is_instance_valid(water_layer):
		water_layer.z_index = -11
		water_layer.z_as_relative = false
	if is_instance_valid(decoration_layer):
		decoration_layer.z_index = -8
		decoration_layer.z_as_relative = false

	rng = RandomNumberGenerator.new()
	if map_seed != 0:
		rng.seed = map_seed
	elif GameState and GameState.world_seed != 0:
		map_seed = GameState.world_seed
		rng.seed = map_seed
	else:
		rng.randomize()
		map_seed = int(rng.get_seed())

	if GameState:
		current_level = clampi(int(GameState.islands_cleared), 0, 3)

	print("World seed:", rng.get_seed(), " Level:", current_level)
	generate_world()

func generate_world():
	"""Main generation function（对标原版步骤 2→3→4）"""
	if map_seed != 0:
		if rng == null:
			rng = RandomNumberGenerator.new()
		rng.seed = map_seed
	elif rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
		map_seed = int(rng.get_seed())

	init_grid()
	generate_locations()
	generate_roads()
	generate_water_blocks()
	generate_secret_place()
	generate_extraction_boat()
	collect_locations()
	render_map()

# 重新生成整张地图（道路写入 grid，无法只重算道路，故整图重来）
func regenerate():
	"""清空并重新生成整张地图"""
	ground_layer.clear()
	generate_world()

func set_seed(seed_value: int):
	"""Set random seed for reproducible generation"""
	map_seed = seed_value
	if rng == null:
		rng = RandomNumberGenerator.new()
	rng.seed = seed_value

func get_generation_info() -> Dictionary:
	"""Return information about the generated world"""
	return {
		"towns": towns,
		"roads": roads.size(),
		"total_blocks": MAP_SIZE_IN_BLOCKS * MAP_SIZE_IN_BLOCKS,
		"town_distribution": analyze_town_distribution(),
		"connectivity_info": get_connectivity_info()
	}

func get_connectivity_info() -> Dictionary:
	"""获取连接性信息"""
	var connected_towns := {}
	var isolated_count := 0

	for road in roads:
		if road.size() >= 2:
			var start_town = road[0]
			var end_town = road[road.size() - 1]
			connected_towns[start_town] = true
			connected_towns[end_town] = true

	isolated_count = towns.size() - connected_towns.size()

	return {
		"connected_towns": connected_towns.size(),
		"isolated_towns": isolated_count,
		"connection_rate": float(connected_towns.size()) / float(towns.size()) if towns.size() > 0 else 0.0
	}

func init_grid():
	"""把 grid 重置为 16×16 全 EMPTY"""
	grid.clear()
	for y in range(MAP_SIZE_IN_BLOCKS):
		var row := []
		row.resize(MAP_SIZE_IN_BLOCKS)
		row.fill(BlockType.EMPTY)
		grid.append(row)

func is_in_grid(x: int, y: int) -> bool:
	"""block 坐标是否在 16×16 网格内"""
	return x >= 0 and x < MAP_SIZE_IN_BLOCKS and y >= 0 and y < MAP_SIZE_IN_BLOCKS

func get_block(x: int, y: int) -> BlockType:
	"""读取 block 类型；越界返回 EMPTY（便于「扫描相邻格」时无需特判边界）"""
	if not is_in_grid(x, y):
		return BlockType.EMPTY
	return grid[y][x]

func set_block(x: int, y: int, type: BlockType):
	"""写入 block 类型（越界忽略）"""
	if is_in_grid(x, y):
		grid[y][x] = type

func is_location(type: BlockType) -> bool:
	"""是否为 5 类地点之一（村庄/城市/军营/医院/消防站）"""
	return type in LOCATION_TYPES

func is_road(type: BlockType) -> bool:
	"""是否为道路（横/纵/十字/丁字）"""
	return type in ROAD_TYPES

func is_water(type: BlockType) -> bool:
	"""是否为水域"""
	return type == BlockType.WATER

func generate_locations():
	"""按关卡数量表，分 5 类用「3×3 邻域全空」算法落子并写入 grid"""
	var counts = LEVEL_LOCATION_COUNTS.get(current_level, LEVEL_LOCATION_COUNTS[0])
	gas_station_count = counts["gas"]

	_place_type(BlockType.VILLAGE, counts["village"])
	_place_type(BlockType.MILITARY, counts["military"])
	_place_type(BlockType.CITY, counts["city"])
	_place_type(BlockType.HOSPITAL, counts["hospital"])
	_place_type(BlockType.FIRESTATION, counts["firestation"])

func _place_type(type: BlockType, count: int):
	"""随机抽格，要求 3×3 邻域全空则在中心落子，否则重抽，直到放满 count 个"""
	var placed := 0
	var attempts := 0
	var max_attempts := count * 500 + 1000
	while placed < count and attempts < max_attempts:
		attempts += 1
		var p := Vector2i(
			rng.randi_range(1, MAP_SIZE_IN_BLOCKS - 2),
			rng.randi_range(1, MAP_SIZE_IN_BLOCKS - 2)
		)
		if is_3x3_clear_at(p):
			set_block(p.x, p.y, type)
			placed += 1
	if placed < count:
		push_warning("地点落子未放满：type=%d 目标 %d 实放 %d" % [type, count, placed])

func is_3x3_clear_at(center: Vector2i) -> bool:
	"""center 周围 3×3 共 9 格在 grid 上全为 EMPTY（越界视为空，照原版）"""
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if get_block(center.x + dx, center.y + dy) != BlockType.EMPTY:
				return false
	return true

func generate_roads():
	"""roads_1 逐行 + roads_2 逐列：连接每行每列的所有可连地点，交叉/贴边支路归一化为对应道路类型"""
	roads.clear()

	# 横向：每一行(y)找所有可连地点，相邻点对之间空格填 ROAD_H
	for y in range(MAP_SIZE_IN_BLOCKS):
		var pts: Array[int] = []
		for x in range(MAP_SIZE_IN_BLOCKS):
			if get_block(x, y) in ROAD_CONNECT_TYPES:
				pts.append(x)
		for i in range(pts.size() - 1):
			var x1 := pts[i]
			var x2 := pts[i + 1]
			for x in range(x1 + 1, x2):
				if get_block(x, y) == BlockType.EMPTY:
					set_block(x, y, BlockType.ROAD_H)
			roads.append(create_straight_path(Vector2i(x1, y), Vector2i(x2, y)))

	# 纵向：每一列(x)找所有可连地点，相邻点对之间 ROAD_H → ROAD_CROSS、EMPTY → ROAD_V
	for x in range(MAP_SIZE_IN_BLOCKS):
		var pts: Array[int] = []
		for y in range(MAP_SIZE_IN_BLOCKS):
			if get_block(x, y) in ROAD_CONNECT_TYPES:
				pts.append(y)
		for i in range(pts.size() - 1):
			var y1 := pts[i]
			var y2 := pts[i + 1]
			for y in range(y1 + 1, y2):
				var b := get_block(x, y)
				if b == BlockType.ROAD_H:
					set_block(x, y, BlockType.ROAD_CROSS)
				elif b == BlockType.EMPTY:
					set_block(x, y, BlockType.ROAD_V)
			roads.append(create_straight_path(Vector2i(x, y1), Vector2i(x, y2)))

	_normalize_road_junction_types()
	print("生成了 ", roads.size(), " 条道路连接")

func _first_two_connectable_in_row(y: int) -> Vector2i:
	"""兼容接口：返回第 y 行最先出现的两个可连地点的 x"""
	var first := -1
	var second := -1
	for x in range(MAP_SIZE_IN_BLOCKS):
		if get_block(x, y) in ROAD_CONNECT_TYPES:
			if first == -1:
				first = x
			elif second == -1:
				second = x
				break
	return Vector2i(first, second)

func _first_two_connectable_in_column(x: int) -> Vector2i:
	"""兼容接口：返回第 x 列最先出现的两个可连地点的 y"""
	var first := -1
	var second := -1
	for y in range(MAP_SIZE_IN_BLOCKS):
		if get_block(x, y) in ROAD_CONNECT_TYPES:
			if first == -1:
				first = y
			elif second == -1:
				second = y
				break
	return Vector2i(first, second)

func _normalize_road_junction_types() -> void:
	for by in range(MAP_SIZE_IN_BLOCKS):
		for bx in range(MAP_SIZE_IN_BLOCKS):
			var type: BlockType = grid[by][bx]
			if not is_road(type):
				continue
			var block := Vector2i(bx, by)
			set_block(bx, by, _road_type_for_connections(_road_connections_for_generation(block, type)))

func _road_connections(left: bool, right: bool, up: bool, down: bool) -> Dictionary:
	return {
		"left": left,
		"right": right,
		"up": up,
		"down": down,
	}

func _road_connections_for_type(type: BlockType) -> Dictionary:
	match type:
		BlockType.ROAD_H:
			return _road_connections(true, true, false, false)
		BlockType.ROAD_H_UP:
			return _road_connections(true, true, true, false)
		BlockType.ROAD_H_DOWN:
			return _road_connections(true, true, false, true)
		BlockType.ROAD_V:
			return _road_connections(false, false, true, true)
		BlockType.ROAD_V_LEFT:
			return _road_connections(true, false, true, true)
		BlockType.ROAD_V_RIGHT:
			return _road_connections(false, true, true, true)
		BlockType.ROAD_CROSS:
			return _road_connections(true, true, true, true)
		_:
			return _road_connections(false, false, false, false)

func _road_connections_for_generation(block: Vector2i, type: BlockType) -> Dictionary:
	var connections := _road_connections_for_type(type)
	if _is_road_connect_location(block + Vector2i(-1, 0)):
		connections["left"] = true
	if _is_road_connect_location(block + Vector2i(1, 0)):
		connections["right"] = true
	if _is_road_connect_location(block + Vector2i(0, -1)):
		connections["up"] = true
	if _is_road_connect_location(block + Vector2i(0, 1)):
		connections["down"] = true
	return connections

func _road_type_for_connections(connections: Dictionary) -> BlockType:
	var left: bool = connections["left"]
	var right: bool = connections["right"]
	var up: bool = connections["up"]
	var down: bool = connections["down"]

	if left and right and up and down:
		return BlockType.ROAD_CROSS
	if left and right:
		if up:
			return BlockType.ROAD_H_UP
		if down:
			return BlockType.ROAD_H_DOWN
		return BlockType.ROAD_H
	if up and down:
		if left:
			return BlockType.ROAD_V_LEFT
		if right:
			return BlockType.ROAD_V_RIGHT
		return BlockType.ROAD_V

	return BlockType.ROAD_CROSS

func _is_road_connect_location(block: Vector2i) -> bool:
	return is_in_grid(block.x, block.y) and get_block(block.x, block.y) in ROAD_CONNECT_TYPES

func generate_water_blocks() -> void:
	"""道路与城镇生成后，将地图外围整个边界块设为 WATER（环岛海洋），内部空地按概率设为内陆湖"""
	var water_count := 0
	for y in range(MAP_SIZE_IN_BLOCKS):
		for x in range(MAP_SIZE_IN_BLOCKS):
			var is_border := (x == 0 or x == MAP_SIZE_IN_BLOCKS - 1 or y == 0 or y == MAP_SIZE_IN_BLOCKS - 1)
			if is_border:
				if get_block(x, y) == BlockType.EMPTY:
					set_block(x, y, BlockType.WATER)
					water_count += 1
				continue
			if get_block(x, y) != BlockType.EMPTY:
				continue
			if rng.randi_range(1, WATER_CHANCE_DENOMINATOR) == 1:
				set_block(x, y, BlockType.WATER)
				water_count += 1
	print("生成了 ", water_count, " 个水域块（包含外围环岛海洋与内陆湖）")

func create_straight_path(start: Vector2i, end: Vector2i) -> Array:
	"""创建两点间的直线路径"""
	var path := []
	var current := start
	path.append(current)

	if start.x == end.x:
		# 垂直移动
		var direction := 1 if end.y > start.y else -1
		while current.y != end.y:
			current.y += direction
			path.append(Vector2i(current))
	elif start.y == end.y:
		# 水平移动
		var direction := 1 if end.x > start.x else -1
		while current.x != end.x:
			current.x += direction
			path.append(Vector2i(current))

	return path

func generate_secret_place():
	"""扫描「3×3 块全空 + 坐标在 2~15」的候选格，随机选一个在中心标 SECRET"""
	var counts = LEVEL_LOCATION_COUNTS.get(current_level, LEVEL_LOCATION_COUNTS[0])
	var secret_count: int = counts["secret"]
	for _i in range(secret_count):
		var candidates: Array[Vector2i] = []

		for cy in range(2, MAP_SIZE_IN_BLOCKS):
			for cx in range(2, MAP_SIZE_IN_BLOCKS):
				var center := Vector2i(cx - 1, cy - 1)
				if is_3x3_clear_at(center):
					candidates.append(center)
		if candidates.is_empty():
			break
		var pick := candidates[rng.randi_range(0, candidates.size() - 1)]
		set_block(pick.x, pick.y, BlockType.SECRET)

func generate_extraction_boat() -> void:
	"""寻找沿海或临水空地，生成唯一的撤离船只地点"""
	var candidates: Array[Vector2i] = []
	for y in range(MAP_SIZE_IN_BLOCKS):
		for x in range(MAP_SIZE_IN_BLOCKS):
			if get_block(x, y) == BlockType.EMPTY:
				var is_coastal := (x == 0 or x == MAP_SIZE_IN_BLOCKS - 1 or y == 0 or y == MAP_SIZE_IN_BLOCKS - 1)
				if not is_coastal:
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							if is_water(get_block(x + dx, y + dy)):
								is_coastal = true
								break
				if is_coastal:
					candidates.append(Vector2i(x, y))
	if not candidates.is_empty():
		var pick = candidates[rng.randi_range(0, candidates.size() - 1)]
		set_block(pick.x, pick.y, BlockType.BOAT_EXTRACTION)
		extraction_boat_pos = Vector2(pick) * BLOCK_PX + Vector2(BLOCK_PX * 0.5, BLOCK_PX * 0.5)

func collect_locations():
	"""遍历 grid，把 5 类地点 + 秘密地点 + 撤离船收集为 locations，并记录 hotspot = block × 1020px"""
	locations.clear()
	towns.clear()
	for y in range(MAP_SIZE_IN_BLOCKS):
		for x in range(MAP_SIZE_IN_BLOCKS):
			var t: BlockType = grid[y][x]
			if not (is_location(t) or t == BlockType.SECRET or t == BlockType.BOAT_EXTRACTION):
				continue
			var block := Vector2i(x, y)
			locations.append({
				"block": block,
				"type": t,
				"hotspot": Vector2(block) * BLOCK_PX,
			})
			if is_location(t):
				towns.append(block)
	print("汇总地点 ", locations.size(), " 个（其中 5 类地点 ", towns.size(), " 个）")
	analyze_connectivity()

func analyze_connectivity():
	"""分析城镇连接情况"""
	var connected_towns := {}
	var isolated_towns := []

	# 统计连接的城镇
	for road in roads:
		if road.size() >= 2:
			var start_town = road[0]
			var end_town = road[road.size() - 1]
			connected_towns[start_town] = true
			connected_towns[end_town] = true

	# 找出孤立的城镇
	for town in towns:
		if not connected_towns.has(town):
			isolated_towns.append(town)

	print("连接的城镇数量: ", connected_towns.size())
	print("孤立的城镇数量: ", isolated_towns.size())
	if isolated_towns.size() > 0:
		print("孤立城镇位置: ", isolated_towns)

func analyze_town_distribution() -> Dictionary:
	"""分析城镇分布的均匀性"""
	if towns.size() < 2:
		return {"average_distance": 0, "min_distance": 0, "max_distance": 0}

	var distances := []
	for i in range(towns.size()):
		for j in range(i + 1, towns.size()):
			distances.append(towns[i].distance_to(towns[j]))

	distances.sort()
	var avg_distance = distances.reduce(func(sum, d): return sum + d, 0) / float(distances.size())

	return {
		"average_distance": avg_distance,
		"min_distance": distances[0],
		"max_distance": distances[distances.size() - 1]
	}

# --- 渲染：草地基底 → 道路 → 装饰（顺序对标 render_map 调用流）---

func render_map():
	"""草地基底 → 水 → 道路足迹 + 地点足迹（共用一次 terrain-connect）→ 实例化地点 → 荒野与森林 → 装饰"""

	render_grass_base()
	render_water_from_grid()

	# 道路与地点足迹铺进同一个路面 terrain，村内小路才能无缝接到村外的路。
	var pavement_cells := {}
	_collect_road_cells(pavement_cells)
	render_locations(pavement_cells)
	render_wilderness()
	_collect_location_arms(pavement_cells)
	if not pavement_cells.is_empty():
		ground_layer.set_cells_terrain_connect(pavement_cells.keys(), 0, 1, false)

	if auto_render_decoration:
		render_decoration()

func render_locations(pavement_cells: Dictionary) -> void:
	"""遍历 locations，按类型 choose 一个模板实例化到 hotspot，并收集其足迹 cells。"""
	if locations_root != null and is_instance_valid(locations_root):
		remove_child(locations_root)
		locations_root.queue_free()
	locations_root = Node2D.new()
	locations_root.name = "Locations"
	locations_root.y_sort_enabled = true
	locations_root.z_index = 0
	locations_root.z_as_relative = true
	add_child(locations_root)

	var registry := _template_registry()
	for loc in locations:
		if not registry.has(loc.type):
			continue
		var pool: SlotPool = registry[loc.type]
		if pool == null:
			continue
		var scene := pool.pick(rng)
		if scene == null:
			continue
		var instance := scene.instantiate()
		var block := instance as LocationTemplate
		if block == null:
			push_warning("模板根节点不是 LocationTemplate：%s" % scene.resource_path)
			instance.free()
			continue
		block.position = loc.hotspot
		locations_root.add_child(block)
		block.build(rng, pavement_cells)

func render_wilderness() -> void:
	"""在所有未使用的空旷地块上生成茂密的森林、猎人哨站清道和野果丛林"""
	if locations_root == null or not is_instance_valid(locations_root):
		return
		
	# 放置撤离船
	if extraction_boat_pos != Vector2.ZERO:
		var boat := BOAT_SCENE.instantiate()
		boat.position = extraction_boat_pos
		locations_root.add_child(boat)
		
	for by in range(MAP_SIZE_IN_BLOCKS):
		for bx in range(MAP_SIZE_IN_BLOCKS):
			if get_block(bx, by) != BlockType.EMPTY:
				continue
				
			var block_org := Vector2(bx, by) * BLOCK_PX
			var roll := rng.randf()
			
			if roll < 0.40:
				_populate_forest(block_org, PINE_TREES, 16, 24, 2)
			elif roll < 0.75:
				_populate_forest(block_org, LEAF_TREES, 16, 24, 3)
			elif roll < 0.88:
				_populate_clearing(block_org)
			else:
				_populate_berry_grove(block_org)

var water_colliders_root: Node2D = null

func _populate_forest(block_org: Vector2, tree_pool: Array, min_trees: int, max_trees: int, bush_count: int) -> void:
	var count := rng.randi_range(min_trees, max_trees)
	var placed_positions: Array[Vector2] = []
	for i in range(count):
		var attempts := 0
		var pos := Vector2.ZERO
		var valid := false
		while attempts < 25 and not valid:
			attempts += 1
			pos = block_org + Vector2(rng.randf_range(50.0, float(BLOCK_PX) - 50.0), rng.randf_range(50.0, float(BLOCK_PX) - 50.0))
			valid = true
			for p in placed_positions:
				if pos.distance_to(p) < 55.0:
					valid = false
					break
		if valid or placed_positions.is_empty():
			placed_positions.append(pos)
			var tree_scene: PackedScene = tree_pool[rng.randi_range(0, tree_pool.size() - 1)]
			var tree: Node2D = tree_scene.instantiate()
			tree.position = pos
			locations_root.add_child(tree)
			
	for b in range(bush_count):
		var b_pos := block_org + Vector2(rng.randf_range(70.0, float(BLOCK_PX) - 70.0), rng.randf_range(70.0, float(BLOCK_PX) - 70.0))
		var bush: Node2D = BERRY_BUSH_SCENE.instantiate()
		bush.position = b_pos
		locations_root.add_child(bush)

func _populate_clearing(block_org: Vector2) -> void:
	var stand: Node2D = DEER_STAND_SCENE.instantiate()
	var center := block_org + Vector2(float(BLOCK_PX) * 0.5, float(BLOCK_PX) * 0.5)
	stand.position = center
	locations_root.add_child(stand)
	
	var tree_scenes: Array = []
	tree_scenes.append_array(PINE_TREES)
	tree_scenes.append_array(LEAF_TREES)
	for i in range(8):
		var angle := float(i) * (TAU / 8.0) + rng.randf_range(-0.2, 0.2)
		var rad := rng.randf_range(160.0, 320.0)
		var tree_pos := center + Vector2(cos(angle), sin(angle)) * rad
		var tree_scene: PackedScene = tree_scenes[rng.randi_range(0, tree_scenes.size() - 1)]
		var tree: Node2D = tree_scene.instantiate()
		tree.position = tree_pos
		locations_root.add_child(tree)
		
	for j in range(3):
		var b_pos := center + Vector2(rng.randf_range(-120.0, 120.0), rng.randf_range(80.0, 150.0))
		var bush: Node2D = BERRY_BUSH_SCENE.instantiate()
		bush.position = b_pos
		locations_root.add_child(bush)

func _populate_berry_grove(block_org: Vector2) -> void:
	var b_count := rng.randi_range(5, 8)
	for i in range(b_count):
		var b_pos := block_org + Vector2(rng.randf_range(80.0, float(BLOCK_PX) - 80.0), rng.randf_range(80.0, float(BLOCK_PX) - 80.0))
		var bush: Node2D = BERRY_BUSH_SCENE.instantiate()
		bush.position = b_pos
		locations_root.add_child(bush)
	var t_count := rng.randi_range(4, 8)
	var tree_scenes: Array = []
	tree_scenes.append_array(PINE_TREES)
	tree_scenes.append_array(LEAF_TREES)
	for j in range(t_count):
		var t_pos := block_org + Vector2(rng.randf_range(80.0, float(BLOCK_PX) - 80.0), rng.randf_range(80.0, float(BLOCK_PX) - 80.0))
		var tree_scene: PackedScene = tree_scenes[rng.randi_range(0, tree_scenes.size() - 1)]
		var tree: Node2D = tree_scene.instantiate()
		tree.position = t_pos
		locations_root.add_child(tree)

func render_grass_base():
	"""用加权随机铺满整张地图的草地基底（100%全覆盖，杜绝黑边和丢块）"""
	for x in range(TOTAL_MAP_SIZE):
		for y in range(TOTAL_MAP_SIZE):
			var r := rng.randf()
			var tile := Vector2i(1, 1) # Default solid base grass
			if r < 0.015:
				tile = Vector2i(2, 3) # flower variant
			elif r < 0.030:
				tile = Vector2i(1, 4) # grass tuft variant
			elif r < 0.045:
				tile = Vector2i(2, 4) # small pebble variant
			ground_layer.set_cell(Vector2i(x, y), 0, tile)

func render_water_from_grid() -> void:
	"""把 water 块图案（pattern 1）绘制到 WaterLayer，每块在 block 内偏移 (2,2)，并生成水体物理碰撞体阻挡玩家与敌人。"""
	water_layer.clear()
	if water_colliders_root == null or not is_instance_valid(water_colliders_root):
		water_colliders_root = Node2D.new()
		water_colliders_root.name = "WaterColliders"
		add_child(water_colliders_root)
	else:
		for child in water_colliders_root.get_children():
			child.free()

	var tile_set: TileSet = water_layer.tile_set
	if tile_set == null or WATER_PATTERN_ID >= tile_set.get_patterns_count():
		return
	var pattern: TileMapPattern = tile_set.get_pattern(WATER_PATTERN_ID)
	for by in range(MAP_SIZE_IN_BLOCKS):
		for bx in range(MAP_SIZE_IN_BLOCKS):
			if get_block(bx, by) != BlockType.WATER:
				continue
			var org := Vector2i(bx, by) * BLOCK_SIZE_IN_TILE + WATER_PATTERN_OFFSET
			water_layer.set_pattern(org, pattern)
			var is_border := (bx == 0 or bx == MAP_SIZE_IN_BLOCKS - 1 or by == 0 or by == MAP_SIZE_IN_BLOCKS - 1)
			if not is_border:
				_create_water_collider(org)
	_create_perimeter_water_boundaries()

func _create_perimeter_water_boundaries() -> void:
	var total_px: float = float(MAP_SIZE_IN_BLOCKS * BLOCK_SIZE_IN_TILE * TILE_PX)
	var border_thickness: float = float(BLOCK_SIZE_IN_TILE * TILE_PX)
	
	var body := StaticBody2D.new()
	body.name = "PerimeterWaterBoundary"
	body.collision_layer = 2 # Obstacle layer
	body.collision_mask = 0
	
	# North ocean boundary
	var n_col := CollisionShape2D.new()
	var n_shape := RectangleShape2D.new()
	n_shape.size = Vector2(total_px + 4000.0, border_thickness + 2000.0)
	n_col.shape = n_shape
	n_col.position = Vector2(total_px * 0.5, border_thickness * 0.5 - 1000.0)
	body.add_child(n_col)
	
	# South ocean boundary
	var s_col := CollisionShape2D.new()
	var s_shape := RectangleShape2D.new()
	s_shape.size = Vector2(total_px + 4000.0, border_thickness + 2000.0)
	s_col.shape = s_shape
	s_col.position = Vector2(total_px * 0.5, total_px - border_thickness * 0.5 + 1000.0)
	body.add_child(s_col)
	
	# West ocean boundary
	var w_col := CollisionShape2D.new()
	var w_shape := RectangleShape2D.new()
	w_shape.size = Vector2(border_thickness + 2000.0, total_px + 4000.0)
	w_col.shape = w_shape
	w_col.position = Vector2(border_thickness * 0.5 - 1000.0, total_px * 0.5)
	body.add_child(w_col)
	
	# East ocean boundary
	var e_col := CollisionShape2D.new()
	var e_shape := RectangleShape2D.new()
	e_shape.size = Vector2(border_thickness + 2000.0, total_px + 4000.0)
	e_col.shape = e_shape
	e_col.position = Vector2(total_px - border_thickness * 0.5 + 1000.0, total_px * 0.5)
	body.add_child(e_col)
	
	water_colliders_root.add_child(body)

func _create_water_collider(tile_org: Vector2i) -> void:
	var body := StaticBody2D.new()
	body.name = "WaterBody_%d_%d" % [tile_org.x, tile_org.y]
	body.position = Vector2(tile_org.x * TILE_PX, tile_org.y * TILE_PX)
	body.collision_layer = 2 # Obstacle layer (blocks player [mask 3], zombies [mask 7], bandits [mask 7])
	body.collision_mask = 0
	
	var col := CollisionPolygon2D.new()
	col.name = "CollisionPolygon2D"
	# Exact boundary coordinates matching 12x12 lake pattern
	var poly := PackedVector2Array([
		Vector2(180, 10),
		Vector2(540, 10),
		Vector2(660, 65),
		Vector2(715, 125),
		Vector2(715, 595),
		Vector2(660, 655),
		Vector2(540, 710),
		Vector2(180, 710),
		Vector2(60, 655),
		Vector2(5, 595),
		Vector2(5, 125),
		Vector2(60, 65)
	])
	col.polygon = poly
	body.add_child(col)
	water_colliders_root.add_child(body)

func _collect_road_cells(road_cells: Dictionary) -> void:
	"""按 grid 中保存的道路类型，把路面 cells 收进共享字典（与地点足迹合并后统一连接）。"""
	for by in range(MAP_SIZE_IN_BLOCKS):
		for bx in range(MAP_SIZE_IN_BLOCKS):
			var type: BlockType = grid[by][bx]
			if is_road(type):
				_add_road_cells_for_type(road_cells, Vector2i(bx, by), type)

func _add_road_cells_for_type(road_cells: Dictionary, block: Vector2i, type: BlockType) -> void:
	match type:
		BlockType.ROAD_H:
			_add_road_rect(road_cells, block, 0, ROAD_START_IN_BLOCK, BLOCK_SIZE_IN_TILE, ROAD_END_IN_BLOCK)
		BlockType.ROAD_H_UP:
			_add_road_rect(road_cells, block, 0, ROAD_START_IN_BLOCK, BLOCK_SIZE_IN_TILE, ROAD_END_IN_BLOCK)
			_add_road_rect(road_cells, block, ROAD_START_IN_BLOCK, 0, ROAD_END_IN_BLOCK, ROAD_END_IN_BLOCK)
		BlockType.ROAD_H_DOWN:
			_add_road_rect(road_cells, block, 0, ROAD_START_IN_BLOCK, BLOCK_SIZE_IN_TILE, ROAD_END_IN_BLOCK)
			_add_road_rect(road_cells, block, ROAD_START_IN_BLOCK, ROAD_START_IN_BLOCK, ROAD_END_IN_BLOCK, BLOCK_SIZE_IN_TILE)
		BlockType.ROAD_V:
			_add_road_rect(road_cells, block, ROAD_START_IN_BLOCK, 0, ROAD_END_IN_BLOCK, BLOCK_SIZE_IN_TILE)
		BlockType.ROAD_V_LEFT:
			_add_road_rect(road_cells, block, ROAD_START_IN_BLOCK, 0, ROAD_END_IN_BLOCK, BLOCK_SIZE_IN_TILE)
			_add_road_rect(road_cells, block, 0, ROAD_START_IN_BLOCK, ROAD_END_IN_BLOCK, ROAD_END_IN_BLOCK)
		BlockType.ROAD_V_RIGHT:
			_add_road_rect(road_cells, block, ROAD_START_IN_BLOCK, 0, ROAD_END_IN_BLOCK, BLOCK_SIZE_IN_TILE)
			_add_road_rect(road_cells, block, ROAD_START_IN_BLOCK, ROAD_START_IN_BLOCK, BLOCK_SIZE_IN_TILE, ROAD_END_IN_BLOCK)
		BlockType.ROAD_CROSS:
			_add_road_rect(road_cells, block, 0, ROAD_START_IN_BLOCK, BLOCK_SIZE_IN_TILE, ROAD_END_IN_BLOCK)
			_add_road_rect(road_cells, block, ROAD_START_IN_BLOCK, 0, ROAD_END_IN_BLOCK, BLOCK_SIZE_IN_TILE)

func _collect_location_arms(pavement_cells: Dictionary) -> void:
	"""地点地块朝相邻道路伸出连接臂，否则道路停在地块边界，进不了村子。"""
	for loc in locations:
		if not (loc.type in ROAD_CONNECT_TYPES):
			continue
		var block: Vector2i = loc.block
		for dir in LOCATION_ARMS:
			var n: Vector2i = block + dir
			if not is_in_grid(n.x, n.y) or not is_road(get_block(n.x, n.y)):
				continue
			_add_arm(pavement_cells, block, dir, LOCATION_ARMS[dir])

## 世界道路连接地点内道路
func _add_arm(pavement_cells: Dictionary, block: Vector2i, dir: Vector2i, arm: Rect2i) -> void:
	var org := block * BLOCK_SIZE_IN_TILE
	var depth: int = arm.size.y if dir.x == 0 else arm.size.x
	for d in depth:
		var slice := _arm_slice(arm, dir, d)
		var touched := false
		for y in range(slice.position.y, slice.end.y):
			for x in range(slice.position.x, slice.end.x):
				var cell := org + Vector2i(x, y)
				touched = touched or pavement_cells.has(cell)
				pavement_cells[cell] = true
		if touched:
			return

## 臂的第 depth 条切片：朝上、朝左的臂从矩形近端往里数，朝下、朝右的从远端倒着数——
## Rect2i 的 position 恒在左上角，而切片必须从贴着邻居的那条边起算。
func _arm_slice(arm: Rect2i, dir: Vector2i, depth: int) -> Rect2i:
	if dir.y < 0:
		return Rect2i(arm.position.x, arm.position.y + depth, arm.size.x, 1)
	if dir.y > 0:
		return Rect2i(arm.position.x, arm.end.y - 1 - depth, arm.size.x, 1)
	if dir.x < 0:
		return Rect2i(arm.position.x + depth, arm.position.y, 1, arm.size.y)
	return Rect2i(arm.end.x - 1 - depth, arm.position.y, 1, arm.size.y)

func _add_road_rect(road_cells: Dictionary, block: Vector2i, x0: int, y0: int, x1: int, y1: int) -> void:
	var org := block * BLOCK_SIZE_IN_TILE
	for y in range(y0, y1):
		for x in range(x0, x1):
			road_cells[org + Vector2i(x, y)] = true

func render_decoration() -> void:
	"""按 grid 地块类型散布装饰"""
	decoration_layer.clear()
	for by in range(MAP_SIZE_IN_BLOCKS):
		for bx in range(MAP_SIZE_IN_BLOCKS):
			var type: BlockType = grid[by][bx]
			var org := Vector2i(bx * DECO_BLOCK_SIZE, by * DECO_BLOCK_SIZE)
			if is_road(type):
				_scatter_road_block(type, org)
			elif is_location(type):
				var sid := _location_deco_source(type)
				var scattering := _location_deco_scattering(type)
				_scatter_band(org, sid, scattering, 0, 0, DECO_BLOCK_SIZE, DECO_BLOCK_SIZE)
			elif is_water(type):
				_scatter_water_block(org)
			else:
				_scatter_band(org, DECO_SRC_GRASS, grass_scattering, 0, 0, DECO_BLOCK_SIZE, DECO_BLOCK_SIZE)

func _location_deco_source(type: BlockType) -> int:
	"""地点类型 → 对应 decoration source（医院/消防站复用城市装饰集）"""
	match type:
		BlockType.VILLAGE: return DECO_SRC_VILLAGE
		BlockType.CITY: return DECO_SRC_CITY
		BlockType.MILITARY: return DECO_SRC_MILITARY
		BlockType.HOSPITAL: return DECO_SRC_CITY
		BlockType.FIRESTATION: return DECO_SRC_CITY
		_: return DECO_SRC_GRASS

func _location_deco_scattering(type: BlockType) -> float:
	match type:
		BlockType.VILLAGE: return village_scattering
		BlockType.CITY: return city_scattering
		BlockType.MILITARY: return military_scattering
		BlockType.HOSPITAL: return hospital_scattering
		BlockType.FIRESTATION: return firestation_scattering
		_: return grass_scattering

func _scatter_water_block(org: Vector2i) -> void:
	_scatter_band(org, DECO_SRC_WATER_EDGE, water_edge_scattering, 0, 0, DECO_BLOCK_SIZE, DECO_BLOCK_SIZE)

func _scatter_road_block(type: BlockType, org: Vector2i):
	"""道路块按 grid 中保存的道路类型散布装饰。"""
	var road_start := DECO_ROAD_START
	var road_end := DECO_ROAD_END
	var road_width := road_end - road_start
	var connections := _road_connections_for_type(type)

	# 道路块会被道路分割最多4块区域
	var grass_bands: Array[Rect2i] = [
		Rect2i(0, 0, road_start, road_start),
		Rect2i(road_end, 0, DECO_BLOCK_SIZE - road_end, road_start),
		Rect2i(0, road_end, road_start, DECO_BLOCK_SIZE - road_end),
		Rect2i(road_end, road_end, DECO_BLOCK_SIZE - road_end, DECO_BLOCK_SIZE - road_end),
	]
	if not connections["left"]:
		grass_bands.append(Rect2i(0, road_start, road_start, road_width))
	if not connections["right"]:
		grass_bands.append(Rect2i(road_end, road_start, DECO_BLOCK_SIZE - road_end, road_width))
	if not connections["up"]:
		grass_bands.append(Rect2i(road_start, 0, road_width, road_start))
	if not connections["down"]:
		grass_bands.append(Rect2i(road_start, road_end, road_width, DECO_BLOCK_SIZE - road_end))

	_scatter_rects(org, DECO_SRC_GRASS, grass_scattering, grass_bands)
	_scatter_road_debris_for_connections(org, connections)

func _scatter_road_debris_for_connections(org: Vector2i, connections: Dictionary) -> void:
	var road_start := DECO_ROAD_START
	var road_end := DECO_ROAD_END
	var road_width := road_end - road_start
	var debris_bands: Array[Rect2i] = []

	if connections["left"] and connections["right"]:
		debris_bands.append(Rect2i(0, road_start, DECO_BLOCK_SIZE, road_width))
	else:
		if connections["left"]:
			debris_bands.append(Rect2i(0, road_start, road_end, road_width))
		if connections["right"]:
			debris_bands.append(Rect2i(road_start, road_start, DECO_BLOCK_SIZE - road_start, road_width))

	if connections["up"] and connections["down"]:
		debris_bands.append(Rect2i(road_start, 0, road_width, DECO_BLOCK_SIZE))
	else:
		if connections["up"]:
			debris_bands.append(Rect2i(road_start, 0, road_width, road_end))
		if connections["down"]:
			debris_bands.append(Rect2i(road_start, road_start, road_width, DECO_BLOCK_SIZE - road_start))

	_scatter_rects(org, DECO_SRC_ROAD, road_debris_scattering, debris_bands)

func _scatter_rects(org: Vector2i, source_id: int, scattering: float, bands: Array[Rect2i]) -> void:
	for band in bands:
		_scatter_band(
			org,
			source_id,
			scattering,
			band.position.x,
			band.position.y,
			band.position.x + band.size.x,
			band.position.y + band.size.y
		)

func _scatter_band(org: Vector2i, source_id: int, scattering: float, x0: int, y0: int, x1: int, y1: int) -> void:
	"""在 block 内 [x0,x1)×[y0,y1) 区域逐格散布装饰。"""
	if x1 <= x0 or y1 <= y0:
		return
	var scattering_density := clampf(scattering / 100.0, 0.0, 1.0)
	if scattering_density <= 0.0:
		return
	var pick := create_pick_random_tile_callable(
		decoration_layer,
		-1,
		_scattering_density_to_factor(scattering_density),
		source_id
	)
	for x in range(x0, x1):
		for y in range(y0, y1):
			var coords: Vector2i = pick.call()
			if coords == Vector2i(-1, -1):
				continue
			decoration_layer.set_cell(org + Vector2i(x, y), source_id, coords)

func _scattering_density_to_factor(scattering_density: float) -> float:
	return 1.0 / scattering_density - 1.0

# 参考: editor/plugins/tiles/tile_map_editor.cpp
func create_pick_random_tile_callable(layer: TileMapLayer, pattern_id: int = -1, scattering: float = 0.0, source_id: int = 0) -> Callable:
	var tile_set := layer.tile_set
	if tile_set == null:
		return func() -> Vector2i:
			return Vector2i(-1, -1)

	if not tile_set.has_source(source_id):
		return func() -> Vector2i:
			return Vector2i(-1, -1)

	var source := tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null:
		return func() -> Vector2i:
			return Vector2i(-1, -1)

	var coords_list: Array[Vector2i] = []

	var cumulative: Array[float] = []
	var sum := 0.0

	if pattern_id >= 0 and pattern_id < tile_set.get_patterns_count():
		var pattern := tile_set.get_pattern(pattern_id)
		for cell in pattern.get_used_cells():
			if pattern.get_cell_source_id(cell) != source_id:
				continue
			var c := pattern.get_cell_atlas_coords(cell)
			sum += source.get_tile_data(c, 0).probability
			coords_list.append(c)
			cumulative.append(sum)
	else:
		for i in range(source.get_tiles_count()):
			var c := source.get_tile_id(i)
			sum += source.get_tile_data(c, 0).probability
			coords_list.append(c)
			cumulative.append(sum)

	return func() -> Vector2i:
		if coords_list.is_empty() or sum <= 0.0:
			return Vector2i(-1, -1)
		var rand := rng.randf_range(0, sum + sum * scattering)
		for i in coords_list.size():
			if cumulative[i] >= rand:
				return coords_list[i]
		return Vector2i(-1, -1)
