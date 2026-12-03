extends State

func start() -> void:
	owner.is_aiming = true
	owner.playback.travel('Aim')

func run() -> void:
	# Keep aiming active on owner
	owner.is_aiming = true
	
	# Transition out if player released aim button, died, or switched to melee
	if not Input.is_action_pressed('aim') or owner.weapon_state == PlayerStateMachine.WeaponState.MELEE_WEAPON:
		owner.is_aiming = false
		if owner.is_moving():
			emit_signal('finished', 'Run')
		else:
			emit_signal('finished', 'Idle')
		return

	# Handle movement input while aiming (ADS walk)
	owner.get_input_direction()
	
	# Update aim direction and animation blend
	var aim_dir: Vector2 = owner.direction_to_mouse()
	if aim_dir.length_squared() > 0.01:
		owner.last_direction = aim_dir
		var param := 'parameters/Aim/%d/blend_position' % owner.weapon_state as String
		owner.animation_tree.set(param, aim_dir)
		owner.animation_tree.set('parameters/Aim/blend_position', owner.weapon_state)
