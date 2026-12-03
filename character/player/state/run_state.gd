extends State


func start() -> void:
	owner.playback.travel('Run')

func run() -> void:
	# Transition to Aim if holding aim action with a ranged firearm
	if owner.weapon_state != PlayerStateMachine.WeaponState.MELEE_WEAPON and Input.is_action_pressed('aim'):
		emit_signal('finished', 'Aim')
		return

	owner.get_input_direction()
	if owner.is_moving():
		var param := 'parameters/Run/WeaponState/%d/blend_position' % owner.weapon_state as String
		owner.animation_tree.set(param, owner.velocity)
	else:
		emit_signal('finished','Idle')
	if owner.weapon_state == PlayerStateMachine.WeaponState.MELEE_WEAPON and Input.is_action_pressed("attack"):
		emit_signal('finished','MeleeAttack')
