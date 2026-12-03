extends Control

class_name MinimapUI

## MinimapUI: Authentic Mini DayZ Island Map.
## Renders the 16x16 procedural island grid, discovered settlements,
## fog of war, and real-time player location crosshair.

@onready var map_canvas: Control = %MapCanvas
@onready var title_label: Label = %TitleLabel
@onready var info_label: Label = %InfoLabel
@onready var coords_label: Label = %CoordsLabel
@onready var close_button: Button = %CloseButton
@onready var scan_radio_btn: Button = get_node_or_null("%ScanRadioBtn")

const MAP_GRID_SIZE := 28
const WORLD_PIXEL_SIZE := 28560.0 # 28 blocks * 1020 px
const CANVAS_SIZE := 480.0
const BLOCK_SIZE := CANVAS_SIZE / float(MAP_GRID_SIZE) # ~17.14 px

var player_ref: Node2D = null
var ground_ref: Node2D = null
var discovered_blocks: Array = [] # 28x28 booleans
var scanned_beacons: Array[Dictionary] = []
var _player_icon: Texture2D = null
var _blink_timer := 0.0
var _explore_timer: float = 0.0

func _ready() -> void:
	visible = false
	_player_icon = load("res://asset/images/minimap/minimap_player-sheet0.png")
	
	# Initialize 28x28 discovered grid (all false initially)
	discovered_blocks.resize(MAP_GRID_SIZE)
	for x in range(MAP_GRID_SIZE):
		var col := []
		col.resize(MAP_GRID_SIZE)
		col.fill(false)
		discovered_blocks[x] = col
		
	# Connect signals
	EventBus.toggle_minimap.connect(toggle_map)
	if close_button:
		close_button.pressed.connect(hide_map)
	if scan_radio_btn:
		scan_radio_btn.pressed.connect(scan_radio_frequencies)
	if map_canvas:
		map_canvas.draw.connect(_on_map_canvas_draw)
		map_canvas.gui_input.connect(_on_map_canvas_gui_input)
		
	# Connect to player spawn
	EventBus.player_spawned.connect(_on_player_spawned)
	
	# Register with SaveManager
	SaveManager.register_provider("minimap", self)

func _exit_tree() -> void:
	if EventBus.toggle_minimap.is_connected(toggle_map):
		EventBus.toggle_minimap.disconnect(toggle_map)
	if EventBus.player_spawned.is_connected(_on_player_spawned):
		EventBus.player_spawned.disconnect(_on_player_spawned)
	if has_node("/root/SaveManager"):
		SaveManager.unregister_provider("minimap")

func _on_player_spawned(p: CharacterBody2D) -> void:
	player_ref = p

func _on_map_canvas_draw() -> void:
	draw_map(map_canvas)

func toggle_map() -> void:
	if visible:
		hide_map()
	else:
		show_map()

func show_map() -> void:
	visible = true
	_find_references()
	_update_exploration()
	if map_canvas:
		map_canvas.queue_redraw()

func hide_map() -> void:
	visible = false

func _find_references() -> void:
	if not is_instance_valid(player_ref):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			player_ref = players[0] as Node2D
			
	if not is_instance_valid(ground_ref):
		ground_ref = get_tree().get_root().find_child("Ground", true, false)

func _process(delta: float) -> void:
	if not visible:
		_explore_timer -= delta
		if _explore_timer <= 0.0:
			_explore_timer = 0.5
			if not is_instance_valid(player_ref):
				_find_references()
			_update_exploration()
		return
		
	_blink_timer += delta * 4.0
	_update_exploration()
	if map_canvas:
		map_canvas.queue_redraw()
		
	if is_instance_valid(player_ref) and coords_label:
		var grid_x := clampi(int(player_ref.global_position.x / 1020.0), 0, MAP_GRID_SIZE - 1)
		var grid_y := clampi(int(player_ref.global_position.y / 1020.0), 0, MAP_GRID_SIZE - 1)
		coords_label.text = "GRID: [%d, %d] | POS: (%d, %d)" % [grid_x + 1, grid_y + 1, int(player_ref.global_position.x), int(player_ref.global_position.y)]

func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause_menu") or event.is_action_pressed("ui_cancel")):
		hide_map()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		toggle_map()
		get_viewport().set_input_as_handled()

## Reveal blocks around the player
func _update_exploration() -> void:
	if not is_instance_valid(player_ref):
		return
	var px := int(player_ref.global_position.x / 1020.0)
	var py := int(player_ref.global_position.y / 1020.0)
	
	# Reveal 2-block radius
	for x in range(maxi(0, px - 2), mini(MAP_GRID_SIZE, px + 3)):
		for y in range(maxi(0, py - 2), mini(MAP_GRID_SIZE, py + 3)):
			discovered_blocks[x][y] = true

## Custom draw function for map canvas
func draw_map(canvas: Control) -> void:
	# Draw background ocean
	canvas.draw_rect(Rect2(0, 0, CANVAS_SIZE, CANVAS_SIZE), Color(0.12, 0.20, 0.28, 1.0))
	
	# Draw grid blocks
	var locations: Array = []
	if is_instance_valid(ground_ref) and "locations" in ground_ref:
		locations = ground_ref.locations
		
	# Draw base island tiles
	for x in range(MAP_GRID_SIZE):
		for y in range(MAP_GRID_SIZE):
			var rect := Rect2(x * BLOCK_SIZE, y * BLOCK_SIZE, BLOCK_SIZE, BLOCK_SIZE)
			var is_revealed: bool = discovered_blocks[x][y]
			
			if not is_revealed:
				# Fog of War
				canvas.draw_rect(rect, Color(0.06, 0.08, 0.1, 0.95))
				canvas.draw_rect(rect, Color(0.12, 0.14, 0.18, 0.3), false, 1.0)
				continue
				
			# Revealed land tile
			var block_color := Color(0.24, 0.35, 0.20, 1.0) # Forest green
			canvas.draw_rect(rect, block_color)
			# Grid border
			canvas.draw_rect(rect, Color(0.18, 0.26, 0.15, 0.6), false, 1.0)
			
	# Draw roads and locations on discovered tiles
	for loc in locations:
		var b: Vector2i = loc.get("block", Vector2i(-1, -1))
		if b.x < 0 or b.x >= MAP_GRID_SIZE or b.y < 0 or b.y >= MAP_GRID_SIZE:
			continue
		if not discovered_blocks[b.x][b.y]:
			continue
			
		var t: int = loc.get("type", 0)
		var center := Vector2(b.x * BLOCK_SIZE + BLOCK_SIZE * 0.5, b.y * BLOCK_SIZE + BLOCK_SIZE * 0.5)
		
		# Road types: 6..12
		if t in range(6, 13):
			canvas.draw_circle(center, 3.0, Color(0.55, 0.52, 0.48, 0.8))
			continue
			
		# Water: 14
		if t == 14:
			var rect := Rect2(b.x * BLOCK_SIZE, b.y * BLOCK_SIZE, BLOCK_SIZE, BLOCK_SIZE)
			canvas.draw_rect(rect, Color(0.12, 0.20, 0.28, 1.0))
			continue
			
		# Settlement markers
		match t:
			1: # VILLAGE
				canvas.draw_circle(center, 7.0, Color(0.9, 0.75, 0.2, 1.0))
				canvas.draw_circle(center, 4.0, Color(0.4, 0.3, 0.1, 1.0))
			2: # CITY
				canvas.draw_rect(Rect2(center.x - 7, center.y - 7, 14, 14), Color(0.95, 0.45, 0.15, 1.0))
				canvas.draw_rect(Rect2(center.x - 4, center.y - 4, 8, 8), Color(0.3, 0.15, 0.05, 1.0))
			3: # MILITARY
				canvas.draw_circle(center, 8.0, Color(0.85, 0.15, 0.15, 1.0))
				canvas.draw_circle(center, 4.0, Color(0.95, 0.95, 0.95, 1.0))
			4: # HOSPITAL
				canvas.draw_rect(Rect2(center.x - 6, center.y - 6, 12, 12), Color(0.2, 0.65, 0.95, 1.0))
				# Cross
				canvas.draw_line(center - Vector2(4, 0), center + Vector2(4, 0), Color.WHITE, 2.0)
				canvas.draw_line(center - Vector2(0, 4), center + Vector2(0, 4), Color.WHITE, 2.0)
			5: # FIRESTATION
				canvas.draw_circle(center, 7.0, Color(0.95, 0.35, 0.1, 1.0))
				canvas.draw_circle(center, 3.0, Color(1.0, 0.8, 0.2, 1.0))
			13: # SECRET
				canvas.draw_circle(center, 6.0, Color(0.7, 0.3, 0.85, 1.0))
			15: # BOAT EXTRACTION
				canvas.draw_rect(Rect2(center.x - 5, center.y - 5, 10, 10), Color(0.2, 0.9, 0.9, 1.0))
				canvas.draw_circle(center, 3.0, Color.WHITE)
				
	# Draw player location icon
	if is_instance_valid(player_ref):
		# Scout perk: reveal nearby entities on the minimap
		if has_node("/root/PerkManager") and PerkManager.has_perk("scout"):
			var ais := get_tree().get_nodes_in_group("ai")
			for ai in ais:
				if is_instance_valid(ai) and ai is Node2D and ai.get("current_state") != 6: # Not dead
					var ai_norm := (ai as Node2D).global_position / WORLD_PIXEL_SIZE
					var ai_canvas := ai_norm * CANVAS_SIZE
					var dot_color := Color(1.0, 0.25, 0.25, 0.85) # Zombie (Red)
					if ai.get("faction") == "bandit":
						dot_color = Color(0.95, 0.1, 0.1, 1.0) # Bandit (Dark red)
					elif ai.get("faction") == "survivor" or ai.get("faction") == "friendly":
						dot_color = Color(0.2, 0.95, 0.3, 1.0) # Friendly (Green)
					elif ai.get("faction") == "prey":
						dot_color = Color(0.9, 0.9, 0.2, 0.8) # Animal (Yellow)
					canvas.draw_circle(ai_canvas, 2.5, dot_color)

		var p_norm := player_ref.global_position / WORLD_PIXEL_SIZE
		var p_canvas := p_norm * CANVAS_SIZE
		
		# Pulsing red circle
		var pulse := (sin(_blink_timer) + 1.0) * 0.5
		var halo_radius := 6.0 + pulse * 4.0
		canvas.draw_circle(p_canvas, halo_radius, Color(1.0, 0.2, 0.2, 0.4))
		
		if _player_icon:
			var icon_size := Vector2(16, 16)
			canvas.draw_texture_rect(_player_icon, Rect2(p_canvas - icon_size * 0.5, icon_size), false)
		else:
			canvas.draw_circle(p_canvas, 4.0, Color(1.0, 0.1, 0.1, 1.0))
			canvas.draw_line(p_canvas - Vector2(7, 0), p_canvas + Vector2(7, 0), Color.WHITE, 1.5)
			canvas.draw_line(p_canvas - Vector2(0, 7), p_canvas + Vector2(0, 7), Color.WHITE, 1.5)

	# Draw Scanned Radio Beacons
	for beacon in scanned_beacons:
		var b_norm: Vector2 = beacon.pos / WORLD_PIXEL_SIZE
		var b_canvas := b_norm * CANVAS_SIZE
		var b_color: Color = beacon.color
		var r_pulse := 4.0 + (sin(_blink_timer * 1.5) + 1.0) * 4.0
		canvas.draw_circle(b_canvas, r_pulse, Color(b_color.r, b_color.g, b_color.b, 0.35))
		canvas.draw_circle(b_canvas, 3.5, b_color)
		canvas.draw_rect(Rect2(b_canvas.x - 5, b_canvas.y - 5, 10, 10), b_color, false, 1.2)

func scan_radio_frequencies() -> void:
	if not is_instance_valid(player_ref):
		return
	var inv: PlayerInventory = player_ref.get_node_or_null("Inventory")
	if not inv:
		return
		
	var has_radio := false
	var has_battery := false
	for slot in inv.equipment_slots:
		if is_instance_valid(slot):
			if slot.get_item_id() == 89: has_radio = true
			if slot.get_item_id() == 85: has_battery = true
			if slot is Gear:
				for sub in slot.slots:
					if is_instance_valid(sub):
						if sub.get_item_id() == 89: has_radio = true
						if sub.get_item_id() == 85: has_battery = true
						
	if not has_radio or not has_battery:
		if info_label:
			info_label.text = "Need Radio (ID 89) + Battery (ID 85)!"
		EventBus.interaction_prompt_updated.emit("[Radio] Need Radio (ID 89) and Battery (ID 85) to triangulate!")
		return
		
	if has_node("/root/AudioManager"):
		var noise_sfx := load("res://asset/media/effect/radio_noise.ogg") as AudioStream
		if noise_sfx:
			AudioManager.play_ui(noise_sfx)
			
	scanned_beacons.clear()
	
	# 1. Bunker Entrances
	for b in get_tree().get_nodes_in_group("bunker_entrances"):
		if is_instance_valid(b) and b is Node2D:
			scanned_beacons.append({"pos": (b as Node2D).global_position, "name": "Bunker", "color": Color(0.95, 0.5, 0.1, 1.0)})
			_reveal_pos((b as Node2D).global_position)
			
	# 2. Coastal Extraction Boat
	for b in get_tree().get_nodes_in_group("extraction_boat"):
		if is_instance_valid(b) and b is Node2D:
			scanned_beacons.append({"pos": (b as Node2D).global_position, "name": "Extraction Boat", "color": Color(0.2, 0.9, 0.9, 1.0)})
			_reveal_pos((b as Node2D).global_position)

	# 3. Secret Monuments
	for grp in ["monolith", "dayz_radio", "biowaste", "secret_tank", "predator"]:
		for s in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(s) and s is Node2D:
				scanned_beacons.append({"pos": (s as Node2D).global_position, "name": "POI", "color": Color(0.8, 0.4, 0.9, 1.0)})
				_reveal_pos((s as Node2D).global_position)

	# 4. Drivable Vehicles
	for v in get_tree().get_nodes_in_group("vehicles"):
		if is_instance_valid(v) and v is Node2D:
			scanned_beacons.append({"pos": (v as Node2D).global_position, "name": "Vehicle", "color": Color(0.3, 0.8, 0.4, 1.0)})
			_reveal_pos((v as Node2D).global_position)

	if info_label:
		info_label.text = "RADIO SCAN: %d beacons detected!" % scanned_beacons.size()
	EventBus.status_message_announced.emit("RADIO SCAN: Triangulated %d emergency beacons!" % scanned_beacons.size())
	if map_canvas:
		map_canvas.queue_redraw()

func _reveal_pos(world_pos: Vector2) -> void:
	var gx := clampi(int(world_pos.x / 1020.0), 0, MAP_GRID_SIZE - 1)
	var gy := clampi(int(world_pos.y / 1020.0), 0, MAP_GRID_SIZE - 1)
	for x in range(maxi(0, gx - 1), mini(MAP_GRID_SIZE, gx + 2)):
		for y in range(maxi(0, gy - 1), mini(MAP_GRID_SIZE, gy + 2)):
			discovered_blocks[x][y] = true

## Check hover over locations for info label
func _on_map_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var pos: Vector2 = event.position
		var bx := clampi(int(pos.x / BLOCK_SIZE), 0, MAP_GRID_SIZE - 1)
		var by := clampi(int(pos.y / BLOCK_SIZE), 0, MAP_GRID_SIZE - 1)
		
		if not discovered_blocks[bx][by]:
			if info_label: info_label.text = "Unexplored Territory"
			return
			
		var desc := "Forest Wilderness"
		if is_instance_valid(ground_ref) and "locations" in ground_ref:
			for loc in ground_ref.locations:
				if loc.get("block", Vector2i(-1, -1)) == Vector2i(bx, by):
					var t: int = loc.get("type", 0)
					match t:
						1: desc = "Village Settlement"
						2: desc = "City Center"
						3: desc = "Military Outpost (High Threat!)"
						4: desc = "Hospital / Medical Center"
						5: desc = "Fire Station"
						13: desc = "Mysterious Location (?)"
						14: desc = "Coastal Waters"
						15: desc = "Coastal Evacuation Boat (Requires Keycard)"
						_:
							if t in range(6, 13):
								desc = "Paved Road"
					break
		if info_label:
			info_label.text = desc

# --- Serialization ---
func serialize() -> Dictionary:
	var serialized_beacons: Array[Dictionary] = []
	for b in scanned_beacons:
		var pos: Vector2 = b.get("pos", Vector2.ZERO)
		serialized_beacons.append({
			"x": pos.x,
			"y": pos.y,
			"label": str(b.get("label", "")),
			"color_r": float(b.get("color", Color.WHITE).r),
			"color_g": float(b.get("color", Color.WHITE).g),
			"color_b": float(b.get("color", Color.WHITE).b)
		})
	return {
		"discovered": discovered_blocks.duplicate(true),
		"scanned_beacons": serialized_beacons
	}

func deserialize(data: Dictionary) -> void:
	if data.has("discovered") and data["discovered"] is Array:
		var loaded: Array = data["discovered"]
		if loaded.size() == MAP_GRID_SIZE:
			discovered_blocks = loaded.duplicate(true)
			if map_canvas:
				map_canvas.queue_redraw()
	if data.has("scanned_beacons") and data["scanned_beacons"] is Array:
		scanned_beacons.clear()
		for item in data["scanned_beacons"]:
			if item is Dictionary:
				scanned_beacons.append({
					"pos": Vector2(float(item.get("x", 0.0)), float(item.get("y", 0.0))),
					"label": str(item.get("label", "")),
					"color": Color(float(item.get("color_r", 1.0)), float(item.get("color_g", 1.0)), float(item.get("color_b", 1.0)))
				})
		if map_canvas:
			map_canvas.queue_redraw()
