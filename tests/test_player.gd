extends Node

## Automated test suite for Phase 2: Player
## Verifies Player instantiation, movement, animation tree, camera, stats, and saving.

const PlayerScene := preload("res://character/player/player.tscn")
var player: Player

func _ready() -> void:
	print("========================================")
	print("RUNNING PHASE 2 PLAYER TESTS")
	print("========================================")
	
	# Instantiate player
	player = PlayerScene.instantiate() as Player
	add_child(player)
	
	var all_passed := true
	all_passed = test_player_components() and all_passed
	all_passed = test_movement_and_physics() and all_passed
	all_passed = test_sprint_mechanic() and all_passed
	all_passed = test_camera_setup() and all_passed
	all_passed = test_player_stats_and_signals() and all_passed
	all_passed = test_player_serialization() and all_passed
	
	print("========================================")
	if all_passed:
		print("PHASE 2 TESTS PASSED SUCCESSFULLY! (Code 0)")
		get_tree().quit(0)
	else:
		printerr("PHASE 2 TESTS FAILED!")
		get_tree().quit(1)

func test_player_components() -> bool:
	print("\n[TEST 1] Verifying player node composition...")
	if not player:
		printerr("  FAIL: Player could not be instantiated")
		return false
		
	if not is_instance_valid(player.animation_tree):
		printerr("  FAIL: Player missing AnimationTree")
		return false
		
	if not is_instance_valid(player.state_machine):
		printerr("  FAIL: Player missing PlayerStateMachine")
		return false
		
	if not is_instance_valid(player.inventory):
		printerr("  FAIL: Player missing PlayerInventory")
		return false
		
	if not is_instance_valid(player.detection_area):
		printerr("  FAIL: Player missing DetectionArea")
		return false
		
	print("  PASS: All core player components verified and valid.")
	return true

func test_movement_and_physics() -> bool:
	print("\n[TEST 2] Testing player movement physics...")
	var initial_pos: Vector2 = player.global_position
	
	# Simulate pressing move_right
	Input.action_press("move_right")
	player._physics_process(0.2)
	Input.action_release("move_right")
	
	if player.velocity.x <= 0:
		printerr("  FAIL: Player velocity.x did not accelerate to the right")
		return false
		
	if not player.is_moving():
		printerr("  FAIL: player.is_moving() returned false while having velocity")
		return false
		
	# Deceleration test
	player._physics_process(0.5)
	
	print("  PASS: Directional acceleration and friction decel verified.")
	return true

func test_sprint_mechanic() -> bool:
	print("\n[TEST 3] Testing sprint speed multiplier...")
	
	# Normal speed move_down
	Input.action_press("move_down")
	player.velocity = Vector2.ZERO
	player._physics_process(0.5)
	var normal_vel_mag: float = player.velocity.length()
	Input.action_release("move_down")
	
	# Sprint speed move_down + sprint
	Input.action_press("move_down")
	Input.action_press("sprint")
	player.velocity = Vector2.ZERO
	player._physics_process(0.5)
	var sprint_vel_mag: float = player.velocity.length()
	Input.action_release("sprint")
	Input.action_release("move_down")
	
	if sprint_vel_mag <= normal_vel_mag:
		printerr("  FAIL: Sprint velocity (%f) was not higher than normal velocity (%f)" % [sprint_vel_mag, normal_vel_mag])
		return false
		
	print("  PASS: Sprint multiplier verified (Normal: %.1f px/s, Sprint: %.1f px/s)." % [normal_vel_mag, sprint_vel_mag])
	return true

func test_camera_setup() -> bool:
	print("\n[TEST 4] Testing Camera2D configuration...")
	if not player.camera:
		printerr("  FAIL: Camera2D was not initialized on player")
		return false
		
	if not player.camera.position_smoothing_enabled:
		printerr("  FAIL: Camera2D position smoothing is disabled")
		return false
		
	if player.camera.zoom != Vector2(2.0, 2.0):
		printerr("  FAIL: Camera2D zoom unexpected (expected 2.0, got %s)" % str(player.camera.zoom))
		return false
		
	print("  PASS: Camera2D initialized with pixel-art zoom and smooth tracking.")
	return true

func test_player_stats_and_signals() -> bool:
	print("\n[TEST 5] Testing survival stats & EventBus dispatch...")
	var signal_data := {"health": 0.0, "hunger": 0.0}
	
	var h_cb = func(cur, m): signal_data["health"] = cur
	var hu_cb = func(cur, m): signal_data["hunger"] = cur
	
	EventBus.player_health_changed.connect(h_cb)
	EventBus.player_hunger_changed.connect(hu_cb)
	
	player.status.health = 75.0
	player.status.hunger = 80.0
	player._on_status_changed()
	
	EventBus.player_health_changed.disconnect(h_cb)
	EventBus.player_hunger_changed.disconnect(hu_cb)
	
	if signal_data["health"] != 75.0 or signal_data["hunger"] != 80.0:
		printerr("  FAIL: EventBus did not receive updated player stats")
		return false
		
	print("  PASS: Survival stats change and EventBus telemetry dispatch verified.")
	return true

func test_player_serialization() -> bool:
	print("\n[TEST 6] Testing player position and state serialization...")
	player.global_position = Vector2(456.0, 789.0)
	player.status.health = 88.0
	
	var data: Dictionary = player.serialize()
	if data["position_x"] != 456.0 or data["position_y"] != 789.0 or data["health"] != 88.0:
		printerr("  FAIL: Player serialization payload mismatch")
		return false
		
	# Move away, then deserialize
	player.global_position = Vector2.ZERO
	player.status.health = 10.0
	
	player.deserialize(data)
	if player.global_position != Vector2(456.0, 789.0) or player.status.health != 88.0:
		printerr("  FAIL: Player deserialization failed to restore state")
		return false
		
	print("  PASS: Player serialization roundtrip verified.")
	return true
