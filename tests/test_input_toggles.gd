extends Node

func _ready() -> void:
	print("--- TESTING UI SHORTCUT TOGGLES IN GAMEWORLD ---")
	var gw_scene = load("res://scenes/world/game_world.tscn")
	var gw = gw_scene.instantiate()
	add_child(gw)
	
	var minimap = gw.get_node("CanvasLayer/MinimapUI")
	var pause_menu = gw.get_node("CanvasLayer/PauseMenu")
	var inv_ui = gw.get_node("CanvasLayer/InventoryUI")
	
	print("Initial states: minimap=", minimap.visible, " pause=", pause_menu.visible, " inv=", inv_ui.visible)
	
	# 1. Test inventory toggle
	print("--- Test 1: Inventory Toggle ---")
	var ev_tab = InputEventAction.new()
	ev_tab.action = "inventory"
	ev_tab.pressed = true
	Input.parse_input_event(ev_tab)
	await get_tree().process_frame
	await get_tree().process_frame
	print("After pressing 'inventory': inv_ui.visible = ", inv_ui.visible)
	
	# Press it again to close
	Input.parse_input_event(ev_tab)
	await get_tree().process_frame
	await get_tree().process_frame
	print("After pressing 'inventory' again: inv_ui.visible = ", inv_ui.visible)
	
	# 2. Test map toggle
	print("--- Test 2: Map Toggle ---")
	var ev_map = InputEventAction.new()
	ev_map.action = "map"
	ev_map.pressed = true
	Input.parse_input_event(ev_map)
	await get_tree().process_frame
	await get_tree().process_frame
	print("After pressing 'map': minimap.visible = ", minimap.visible)
	
	# Press it again to close
	Input.parse_input_event(ev_map)
	await get_tree().process_frame
	await get_tree().process_frame
	print("After pressing 'map' again: minimap.visible = ", minimap.visible)
	
	# 3. Test pause toggle
	print("--- Test 3: Pause Menu Toggle ---")
	var ev_esc = InputEventAction.new()
	ev_esc.action = "pause_menu"
	ev_esc.pressed = true
	Input.parse_input_event(ev_esc)
	await get_tree().process_frame
	await get_tree().process_frame
	print("After pressing 'pause_menu': pause_menu.visible = ", pause_menu.visible, " paused=", get_tree().paused)
	
	# Press it again to resume
	Input.parse_input_event(ev_esc)
	await get_tree().process_frame
	await get_tree().process_frame
	print("After pressing 'pause_menu' again: pause_menu.visible = ", pause_menu.visible, " paused=", get_tree().paused)
	
	gw.queue_free()
	get_tree().quit(0)
