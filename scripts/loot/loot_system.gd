extends Node

class_name LootSystem

## Central loot management system.
## Handles spawning items into the world, rolling from weighted loot tables,
## populating searchable objects (vehicles, tents, crates), and saving/loading world items.

static var instance: LootSystem

var _spawned_items: Array[Item] = []
var _opened_containers: Dictionary = {}
var items_container_ref: Node2D = null

func _enter_tree() -> void:
	instance = self

func _ready() -> void:
	SaveManager.register_provider("loot", self)

## Spawn an item into the world at a specific position
func spawn_item(item_id: int, pos: Vector2, parent: Node2D, count: int = 1) -> Item:
	var item: Item = ItemCreator.create_item_from_id(item_id)
	if not item:
		return null
		
	if item is NumberItem:
		item.number = count
		
	parent.add_child(item)
	item.global_position = pos
	item.update_ground_visual()
	_spawned_items.append(item)
	
	# Connect to tree_exited to clean up tracking when picked up
	item.tree_exited.connect(func():
		_spawned_items.erase(item)
	)
	
	return item

## Spawn random loot from a category at a given position
func spawn_category_loot(category: LootTables.LootCategory, pos: Vector2, parent: Node2D, rng: RandomNumberGenerator = null) -> Item:
	var entry := LootTables.roll_item(category, rng)
	if entry.is_empty():
		return null
	return spawn_item(entry["id"], pos, parent, entry.get("count", 1))

## Populate a container node (like a Vehicle or Crate) with loot from appropriate table
func populate_container(container: Node, category: LootTables.LootCategory, parent: Node2D, rng: RandomNumberGenerator = null) -> Array[Item]:
	var result: Array[Item] = []
	var container_id := container.get_instance_id()
	if _opened_containers.has(container_id):
		return result
	_opened_containers[container_id] = true
	
	# Check for LootAnchors child
	var anchors: Node = container.get_node_or_null("LootAnchors")
	if anchors and anchors.get_child_count() > 0:
		for marker in anchors.get_children():
			var item := spawn_category_loot(category, marker.global_position, parent, rng)
			if item:
				result.append(item)
	else:
		# Default offset around container
		var num_items := rng.randi_range(1, 2) if rng else randi_range(1, 2)
		for i in range(num_items):
			var offset := Vector2(rng.randf_range(-30, 30), rng.randf_range(15, 35)) if rng else Vector2(randf_range(-30, 30), randf_range(15, 35))
			var item := spawn_category_loot(category, container.global_position + offset, parent, rng)
			if item:
				result.append(item)
				
	return result

## Map location type to appropriate loot category
static func get_category_for_block_type(block_type: int) -> LootTables.LootCategory:
	# Matches ground.gd BlockType enum
	match block_type:
		1: # VILLAGE
			return LootTables.LootCategory.RESIDENTIAL
		2: # CITY
			return LootTables.LootCategory.RESIDENTIAL
		3: # MILITARY
			return LootTables.LootCategory.MILITARY
		4: # HOSPITAL
			return LootTables.LootCategory.MEDICAL
		5: # FIRESTATION
			return LootTables.LootCategory.INDUSTRIAL
		13: # SECRET
			return LootTables.LootCategory.MILITARY
		_:
			return LootTables.LootCategory.RANDOM_WORLD

## Populate loot inside all generated buildings
func populate_building_loot(ground: Node2D, parent: Node2D, rng: RandomNumberGenerator = null) -> int:
	var count := 0
	if not ground:
		return 0
	var locations_root = ground.get_node_or_null("Locations")
	if not locations_root:
		return 0
		
	for loc_child in locations_root.get_children():
		# Direct objects under locations (e.g. DeerStand in clearings, cars, etc.)
		var loc_child_name := loc_child.name.to_lower()
		if "deer" in loc_child_name or "stand" in loc_child_name:
			var num_items := rng.randi_range(1, 2) if rng else randi_range(1, 2)
			for i in range(num_items):
				var offset := Vector2(rng.randf_range(-16, 16), rng.randf_range(0, 20))
				var item := spawn_category_loot(LootTables.LootCategory.HUNTING, loc_child.global_position + offset, parent, rng)
				if item:
					count += 1
		elif "car" in loc_child_name or "wreck" in loc_child_name:
			var num_items := rng.randi_range(1, 2) if rng else randi_range(1, 2)
			if has_node("/root/PerkManager") and PerkManager.has_perk("trunk_digger"):
				num_items = mini(3, num_items + 1)
			for i in range(num_items):
				var offset := Vector2(rng.randf_range(-20, 20), rng.randf_range(10, 25))
				var item := spawn_category_loot(LootTables.LootCategory.CAR_TRUNK, loc_child.global_position + offset, parent, rng)
				if item:
					count += 1

		var slots = loc_child.get_node_or_null("Slots")
		if not slots:
			continue
		for slot_child in slots.get_children():
			if slot_child is Building:
				var building: Building = slot_child
				var bname := building.name.to_lower()
				var cat := LootTables.LootCategory.RESIDENTIAL
				if "milit" in bname or "gun" in bname:
					cat = LootTables.LootCategory.MILITARY
				elif "hosp" in bname or "medic" in bname or "clinic" in bname:
					cat = LootTables.LootCategory.MEDICAL
				elif "fire" in bname or "garage" in bname or "ware" in bname:
					cat = LootTables.LootCategory.INDUSTRIAL
				elif "police" in bname:
					cat = LootTables.LootCategory.POLICE
				elif "deer" in bname or "stand" in bname or "hunt" in bname or "camp" in bname:
					cat = LootTables.LootCategory.HUNTING
					
				var interior_pos := building.global_position
				var interior_shape = building.get_node_or_null("Inside/InteriorArea/CollisionShape2D")
				if interior_shape:
					interior_pos = interior_shape.global_position
					
				var num_items := rng.randi_range(1, 3) if rng else randi_range(1, 3)
				for i in range(num_items):
					var offset := Vector2(
						rng.randf_range(-25, 25) if rng else randf_range(-25, 25),
						rng.randf_range(-20, 20) if rng else randf_range(-20, 20)
					)
					var item := spawn_category_loot(cat, interior_pos + offset, parent, rng)
					if item:
						count += 1
	print("LootSystem: Seeded %d building interior items." % count)
	return count

## Spawn initial world loot for all generated locations
func populate_world_loot(locations: Array, parent: Node2D, rng: RandomNumberGenerator = null) -> int:
	items_container_ref = parent
	var total_spawned := 0
	for loc in locations:
		var btype: int = loc.get("type", 1)
		var hotspot: Vector2 = loc.get("hotspot", Vector2.ZERO)
		var cat := get_category_for_block_type(btype)
		
		# Spawn 2-4 items per location block near buildings/roads
		var count := rng.randi_range(2, 4) if rng else randi_range(2, 4)
		for i in range(count):
			var offset := Vector2(
				rng.randf_range(150, 850) if rng else randf_range(150, 850),
				rng.randf_range(150, 850) if rng else randf_range(150, 850)
			)
			var item := spawn_category_loot(cat, hotspot + offset, parent, rng)
			if item:
				total_spawned += 1
				
	_spawn_evacuation_keycard(locations, parent, rng)
	print("LootSystem: Seeded %d world items across %d locations." % [total_spawned, locations.size()])
	return total_spawned

func _spawn_evacuation_keycard(locations: Array, parent: Node2D, rng: RandomNumberGenerator = null) -> void:
	if locations.is_empty():
		return
	var targets := locations.filter(func(l): return l.get("type") in [3, 13])
	if targets.is_empty():
		targets = locations.filter(func(l): return l.get("type") in [1, 2, 4, 5])
	if targets.is_empty():
		targets = locations
	var chosen: Dictionary = targets[rng.randi_range(0, targets.size() - 1) if rng else randi_range(0, targets.size() - 1)]
	var hotspot: Vector2 = chosen.get("hotspot", Vector2.ZERO)
	var offset := Vector2(
		rng.randf_range(300, 700) if rng else randf_range(300, 700),
		rng.randf_range(300, 700) if rng else randf_range(300, 700)
	)
	var keycard := spawn_item(202, hotspot + offset, parent, 1)
	if keycard:
		print("LootSystem: Evacuation Keycard spawned at position ", keycard.global_position)

# --- Serialization ---
func serialize() -> Dictionary:
	var items_data: Array[Dictionary] = []
	for item in _spawned_items:
		if is_instance_valid(item):
			var count := 1
			if item is NumberItem:
				count = item.number
			items_data.append({
				"id": item.get_item_id(),
				"count": count,
				"x": item.global_position.x,
				"y": item.global_position.y
			})
	return {
		"items": items_data,
		"opened_containers": _opened_containers.keys()
	}

func deserialize(data: Dictionary) -> void:
	# Clear existing spawned items
	for item in _spawned_items:
		if is_instance_valid(item):
			item.queue_free()
	_spawned_items.clear()
	
	if data.has("opened_containers"):
		for id in data["opened_containers"]:
			_opened_containers[id] = true
			
	if data.has("items"):
		var parent: Node2D = items_container_ref
		if not is_instance_valid(parent):
			var tree := get_tree()
			if tree:
				var world := tree.get_first_node_in_group("world")
				if is_instance_valid(world) and "items_container" in world:
					parent = world.items_container
					
		if is_instance_valid(parent):
			for item_data in data["items"]:
				var item_id: int = item_data.get("id", 0)
				var count: int = item_data.get("count", 1)
				var pos := Vector2(item_data.get("x", 0.0), item_data.get("y", 0.0))
				spawn_item(item_id, pos, parent, count)
