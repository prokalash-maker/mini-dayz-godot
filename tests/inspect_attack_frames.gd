extends SceneTree

func _init() -> void:
	print("--- INSPECTING MELEE FRAMES IN PLAYER VS ZED ---")
	# In player:
	# melee_attack_up: frames 20, 21 (Row 5, cols 0, 1)
	# melee_attack_down: frames 22, 23 (Row 5, cols 2, 3)
	# melee_attack_left: frames 24, 25 (Row 6, cols 0, 1)
	# melee_attack_right: frames 26, 27 (Row 6, cols 2, 3)
	print("Row 5 col 0,1: Attack UP")
	print("Row 5 col 2,3: Attack DOWN")
	print("Row 6 col 0,1: Attack LEFT")
	print("Row 6 col 2,3: Attack RIGHT")
	quit(0)
