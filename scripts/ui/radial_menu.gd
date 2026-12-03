extends Control

class_name RadialFastWheel

## RadialFastWheel: Tactical Circular Fast-Select Wheel for weapons and survival consumables.
## Activated by holding [Q] on keyboard or [LB] on controller.
## Slows game time (0.25x) while open, allowing quick intuitive equipment swaps in combat.

@export var player: CharacterBody2D

enum WheelSlot {
	MAIN_WEAPON = 0,
	PISTOL = 1,
	MELEE = 2,
	MEDICAL = 3,
	CONSUMABLE = 4,
	UTILITY = 5
}

const SECTOR_COUNT := 6
const SECTOR_ANGLE := TAU / float(SECTOR_COUNT)
const WHEEL_RADIUS := 130.0
const INNER_RADIUS := 45.0

var is_open: bool = false
var active_sector: int = -1
var _font: Font = null

func _ready() -> void:
	visible = false
	z_index = 100
	_font = load("res://asset/fonts/minidayz.ttf") as Font
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.game_over.connect(_on_game_over)
	EventBus.game_paused.connect(_on_game_paused)

func _exit_tree() -> void:
	if is_open or Engine.time_scale != 1.0:
		Engine.time_scale = 1.0
	if EventBus.player_spawned.is_connected(_on_player_spawned):
		EventBus.player_spawned.disconnect(_on_player_spawned)
	if EventBus.game_over.is_connected(_on_game_over):
		EventBus.game_over.disconnect(_on_game_over)
	if EventBus.game_paused.is_connected(_on_game_paused):
		EventBus.game_paused.disconnect(_on_game_paused)

func _on_player_spawned(p: CharacterBody2D) -> void:
	player = p

func _on_game_over(_reason: String) -> void:
	_force_close()

func _on_game_paused(paused: bool) -> void:
	if paused:
		_force_close()

func _force_close() -> void:
	is_open = false
	visible = false
	active_sector = -1
	Engine.time_scale = 1.0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("radial_menu") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Q):
		open_wheel()
	elif event.is_action_released("radial_menu") or (event is InputEventKey and not event.pressed and event.physical_keycode == KEY_Q):
		close_wheel()

func _process(_delta: float) -> void:
	if not is_open:
		return

	# Calculate selection angle relative to screen center
	var center := get_viewport_rect().size * 0.5
	var input_vec := Vector2.ZERO
	var threshold: float = 25.0

	if has_node("/root/PlatformManager") and PlatformManager.is_using_controller():
		threshold = 0.35
		input_vec = Vector2(
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		)
		if input_vec.length() < 0.25:
			input_vec = Vector2(
				Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
				Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
			)
	else:
		input_vec = get_global_mouse_position() - center

	if input_vec.length() > threshold:
		var angle := fposmod(input_vec.angle() + (SECTOR_ANGLE * 0.5), TAU)
		active_sector = int(angle / SECTOR_ANGLE) % SECTOR_COUNT
	else:
		active_sector = -1
	queue_redraw()

func open_wheel() -> void:
	if not is_instance_valid(player) or player.is_dead:
		return
	is_open = true
	visible = true
	Engine.time_scale = 0.25 # Tactical bullet-time slowdown
	active_sector = -1
	queue_redraw()

func close_wheel() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	Engine.time_scale = 1.0 # Restore normal time
	
	if active_sector != -1:
		_execute_slot_action(active_sector)

func _execute_slot_action(slot_idx: int) -> void:
	if not is_instance_valid(player):
		return
	var inv: PlayerInventory = player.get_node_or_null("Inventory")
	if not inv:
		return

	match slot_idx:
		WheelSlot.MAIN_WEAPON:
			if is_instance_valid(inv.equipment_slots[PlayerInventory.EquipmentType.MAIN_WEAPON]):
				if "state_machine" in player and is_instance_valid(player.state_machine):
					player.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MAIN_WEAPON, true)
				else:
					player.weapon_state = PlayerStateMachine.WeaponState.MAIN_WEAPON
					player.update_weapon_hud()
				EventBus.interaction_prompt_updated.emit("Equipped Main Firearm")
		WheelSlot.PISTOL:
			if is_instance_valid(inv.equipment_slots[PlayerInventory.EquipmentType.PISTOL]):
				if "state_machine" in player and is_instance_valid(player.state_machine):
					player.state_machine.switch_weapon(PlayerStateMachine.WeaponState.PISTOL, true)
				else:
					player.weapon_state = PlayerStateMachine.WeaponState.PISTOL
					player.update_weapon_hud()
				EventBus.interaction_prompt_updated.emit("Equipped Sidearm")
		WheelSlot.MELEE:
			if "state_machine" in player and is_instance_valid(player.state_machine):
				player.state_machine.switch_weapon(PlayerStateMachine.WeaponState.MELEE_WEAPON, true)
			else:
				player.weapon_state = PlayerStateMachine.WeaponState.MELEE_WEAPON
				player.update_weapon_hud()
			EventBus.interaction_prompt_updated.emit("Equipped Melee Weapon")
		WheelSlot.MEDICAL:
			# Bandage (23), Rag (22), Blood Bag (81), Saline Bag (80), Morphine (26), Vitamins (24)
			_quick_use_matching_item([23, 22, 81, 80, 26, 24])
		WheelSlot.CONSUMABLE:
			# Food & Drink
			_quick_use_matching_item([54, 55, 57, 58, 59, 62, 63, 64, 71, 82, 83])
		WheelSlot.UTILITY:
			# Radio (89), Road Flare (27), Heat Pack (84)
			_quick_use_matching_item([89, 27, 84])

func _quick_use_matching_item(ids: Array[int]) -> void:
	var inv: PlayerInventory = player.get_node_or_null("Inventory")
	if not inv:
		return
	for i in range(inv.equipment_slots.size()):
		var slot = inv.equipment_slots[i]
		if is_instance_valid(slot) and slot.get_item_id() in ids:
			_consume_or_use(slot, i, -1, inv)
			return
		if is_instance_valid(slot) and slot is Gear:
			for j in range(slot.slots.size()):
				var sub = slot.slots[j]
				if is_instance_valid(sub) and sub.get_item_id() in ids:
					_consume_or_use(sub, i, j, inv)
					return
	EventBus.interaction_prompt_updated.emit("No compatible item in inventory!")

func _consume_or_use(item: Item, main_idx: int, sub_idx: int, inv: PlayerInventory) -> void:
	var item_id: int = item.get_item_id()
	var name_str := item.get_item_name()
	if item_id == 89:
		# Radio: scan emergency frequencies without consuming the radio!
		var minimap: Node = get_tree().get_root().find_child("MinimapUI", true, false)
		if is_instance_valid(minimap) and minimap.has_method("scan_radio_frequencies"):
			minimap.scan_radio_frequencies()
		else:
			EventBus.status_message_announced.emit("Radio activated: scanning frequencies...")
		return
	if item_id == 27 and has_node("/root/ItemActionTable") and ItemActionTable.has_method("throw_flare"):
		ItemActionTable.throw_flare(item)
		return
	if is_instance_valid(SurvivalSystem.instance):
		var res: Dictionary = SurvivalSystem.instance.use_item(item, player)
		if res.get("success", false):
			inv.update_inventory_ui()
			EventBus.interaction_prompt_updated.emit("Quick-used: " + name_str)
			return
	if item is NumberItem and item.number > 1:
		item.number -= 1
	else:
		if sub_idx == -1: inv.equipment_slots[main_idx] = null
		else: (inv.equipment_slots[main_idx] as Gear).slots[sub_idx] = null
		item.queue_free()
	inv.update_inventory_ui()
	EventBus.interaction_prompt_updated.emit("Quick-used: " + name_str)

func _draw() -> void:
	if not is_open:
		return

	var center := get_viewport_rect().size * 0.5
	var slot_names := [
		"PRIMARY\nRIFLE",
		"SIDEARM\nPISTOL",
		"MELEE\nWEAPON",
		"QUICK\nMEDIC",
		"QUICK\nFOOD/DRINK",
		"UTILITY\nRADIO/FLARE"
	]

	# Draw background darkened circle
	draw_circle(center, WHEEL_RADIUS + 8.0, Color(0.08, 0.08, 0.1, 0.75))
	draw_circle(center, INNER_RADIUS, Color(0.04, 0.04, 0.06, 0.95))

	for i in range(SECTOR_COUNT):
		var is_selected := (i == active_sector)
		var start_a := (i * SECTOR_ANGLE) - (SECTOR_ANGLE * 0.5)
		var end_a := start_a + SECTOR_ANGLE
		var mid_a := (start_a + end_a) * 0.5

		# Segment fill
		var arc_color := Color(0.85, 0.65, 0.15, 0.45) if is_selected else Color(0.18, 0.20, 0.25, 0.35)
		var line_color := Color(1.0, 0.85, 0.25, 0.95) if is_selected else Color(0.4, 0.42, 0.48, 0.6)

		# Draw segment arc
		draw_arc(center, WHEEL_RADIUS, start_a, end_a, 16, line_color, 2.0 if is_selected else 1.2)
		
		# Divider spokes
		var spoke := center + (Vector2.from_angle(start_a) * WHEEL_RADIUS)
		draw_line(center + (Vector2.from_angle(start_a) * INNER_RADIUS), spoke, line_color, 1.2)

		# Label in segment
		var text_pos := center + (Vector2.from_angle(mid_a) * (INNER_RADIUS + (WHEEL_RADIUS - INNER_RADIUS) * 0.52))
		if _font:
			var txt: String = slot_names[i]
			var txt_color := Color(1.0, 0.95, 0.6, 1.0) if is_selected else Color(0.8, 0.82, 0.86, 0.85)
			draw_string(_font, text_pos + Vector2(-28, -6), txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 10, txt_color)

	# Center reticle
	draw_arc(center, INNER_RADIUS, 0, TAU, 32, Color(0.5, 0.55, 0.6, 0.8), 1.5)
	if _font:
		draw_string(_font, center + Vector2(-20, 4), "SELECT", HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(0.7, 0.75, 0.8, 0.7))
