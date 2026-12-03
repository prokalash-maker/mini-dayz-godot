extends Node

class_name ChunkManager

## ChunkManager: Procedural World Chunk Streaming & Optimization System
## Streams world chunks in a radius around the player.
## Dispatches EventBus.chunk_loaded and EventBus.chunk_unloaded signals.
## Optimizes performance by culling/pausing processing on distant location templates,
## reducing active physics colliders and memory pressure (designed for 60 FPS & Nintendo Switch).

const BLOCK_SIZE_IN_TILE: int = 17
const TILE_PX: int = 60
const BLOCK_PX: int = BLOCK_SIZE_IN_TILE * TILE_PX # 1020
const MAP_SIZE_IN_BLOCKS: int = 28

@export var load_radius: int = 4 # 4 = 9x9 chunks (9180px active around player)
@export var cull_distant_locations: bool = false
@export var update_interval_sec: float = 0.2

var active_chunks: Dictionary = {} # Vector2i -> bool
var current_chunk_coord: Vector2i = Vector2i(-9999, -9999)
var chunk_locations: Dictionary = {} # Vector2i -> Array[Node2D]

var player_ref: Node2D = null
var ground_ref: Node2D = null
var _accumulated_time: float = 0.0

func _ready() -> void:
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.player_moved.connect(_on_player_moved)

func _exit_tree() -> void:
	if EventBus.player_spawned.is_connected(_on_player_spawned):
		EventBus.player_spawned.disconnect(_on_player_spawned)
	if EventBus.player_moved.is_connected(_on_player_moved):
		EventBus.player_moved.disconnect(_on_player_moved)

func setup(player: Node2D, ground: Node2D = null) -> void:
	player_ref = player
	if ground:
		ground_ref = ground
		index_locations(ground)
	if player_ref:
		update_player_position(player_ref.global_position, true)

func _on_player_spawned(p: CharacterBody2D) -> void:
	player_ref = p
	if is_instance_valid(player_ref):
		update_player_position(player_ref.global_position, true)

func _on_player_moved(pos: Vector2) -> void:
	var coord := get_chunk_coord(pos)
	if coord != current_chunk_coord:
		update_player_position(pos)

func _process(delta: float) -> void:
	_accumulated_time += delta
	if _accumulated_time >= update_interval_sec:
		_accumulated_time = 0.0
		if is_instance_valid(player_ref):
			var coord := get_chunk_coord(player_ref.global_position)
			if coord != current_chunk_coord:
				update_player_position(player_ref.global_position)

static func get_chunk_coord(world_pos: Vector2) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / float(BLOCK_PX))),
		int(floor(world_pos.y / float(BLOCK_PX)))
	)

static func get_chunk_world_pos(chunk_coord: Vector2i) -> Vector2:
	return Vector2(chunk_coord.x * BLOCK_PX, chunk_coord.y * BLOCK_PX)

static func get_chunk_center_pos(chunk_coord: Vector2i) -> Vector2:
	return Vector2(
		(float(chunk_coord.x) + 0.5) * float(BLOCK_PX),
		(float(chunk_coord.y) + 0.5) * float(BLOCK_PX)
	)

static func get_chunk_bounds_rect(chunk_coord: Vector2i) -> Rect2:
	return Rect2(Vector2(chunk_coord) * float(BLOCK_PX), Vector2(BLOCK_PX, BLOCK_PX))

static func is_valid_chunk_coord(coord: Vector2i) -> bool:
	return coord.x >= 0 and coord.x < MAP_SIZE_IN_BLOCKS and coord.y >= 0 and coord.y < MAP_SIZE_IN_BLOCKS

func is_chunk_active(coord: Vector2i) -> bool:
	return active_chunks.has(coord)

func is_point_in_active_chunk(pos: Vector2) -> bool:
	return is_chunk_active(get_chunk_coord(pos))

func get_active_chunk_count() -> int:
	return active_chunks.size()

func get_active_chunks() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for c in active_chunks.keys():
		result.append(c)
	return result

func index_locations(ground: Node2D) -> void:
	chunk_locations.clear()
	ground_ref = ground
	if not ground:
		return
		
	var loc_root := ground.get_node_or_null("Locations")
	if not loc_root:
		return
		
	for child in loc_root.get_children():
		var node := child as Node2D
		if not node:
			continue
		var chunk_coord := get_chunk_coord(node.position + Vector2(16.0, 16.0))
		if not chunk_locations.has(chunk_coord):
			chunk_locations[chunk_coord] = []
		chunk_locations[chunk_coord].append(node)
		
	# Sync all location states with current active chunk set
	if cull_distant_locations:
		for coord in chunk_locations.keys():
			var is_active: bool = active_chunks.has(coord)
			_set_chunk_locations_active(coord, is_active)

func update_player_position(pos: Vector2, force: bool = false) -> void:
	var new_chunk := get_chunk_coord(pos)
	if not force and new_chunk == current_chunk_coord:
		return
		
	current_chunk_coord = new_chunk
	
	# Determine set of required chunks
	var required: Dictionary = {}
	for dy in range(-load_radius, load_radius + 1):
		for dx in range(-load_radius, load_radius + 1):
			var c := new_chunk + Vector2i(dx, dy)
			if is_valid_chunk_coord(c):
				required[c] = true
				
	# Find chunks to unload
	var to_unload: Array[Vector2i] = []
	for c in active_chunks.keys():
		if not required.has(c):
			to_unload.append(c)
			
	# Find chunks to load
	var to_load: Array[Vector2i] = []
	for c in required.keys():
		if not active_chunks.has(c):
			to_load.append(c)
			
	# Execute unloads first
	for c in to_unload:
		active_chunks.erase(c)
		if cull_distant_locations:
			_set_chunk_locations_active(c, false)
		EventBus.chunk_unloaded.emit(c)
		
	# Execute loads
	for c in to_load:
		active_chunks[c] = true
		if cull_distant_locations:
			_set_chunk_locations_active(c, true)
		EventBus.chunk_loaded.emit(c)

func _set_chunk_locations_active(chunk_coord: Vector2i, active: bool) -> void:
	if not chunk_locations.has(chunk_coord):
		return
	for node in chunk_locations[chunk_coord]:
		if is_instance_valid(node):
			node.visible = active
			node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED

func force_load_all() -> void:
	"""Force loads all valid chunks across the 16x16 world grid"""
	for y in range(MAP_SIZE_IN_BLOCKS):
		for x in range(MAP_SIZE_IN_BLOCKS):
			var c := Vector2i(x, y)
			if not active_chunks.has(c):
				active_chunks[c] = true
				if cull_distant_locations:
					_set_chunk_locations_active(c, true)
				EventBus.chunk_loaded.emit(c)
