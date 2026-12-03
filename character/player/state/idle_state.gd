extends State


func start() -> void:
	var param := 'parameters/Idle/%d/blend_position' % owner.weapon_state as String
	owner.animation_tree.set(param, owner.last_direction)
	owner.playback.travel('Idle')

func run() -> void:
	if owner.weapon_state != PlayerStateMachine.WeaponState.MELEE_WEAPON and Input.is_action_pressed('aim'):
		emit_signal('finished','Aim')
		return
	owner.get_input_direction()
	if owner.is_moving():
		emit_signal('finished','Run')
		return
	if owner.weapon_state == PlayerStateMachine.WeaponState.MELEE_WEAPON and Input.is_action_pressed("attack"):
		owner.direction_to_mouse()
		emit_signal('finished','MeleeAttack')
		return
