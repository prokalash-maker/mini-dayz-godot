extends Node

class_name PlayerStateMachine


const states := ['Idle', 'Run', 'MeleeAttack', 'Aim']


enum WeaponState {
	MAIN_WEAPON, PISTOL, MELEE_WEAPON
}


@onready
var weapon_switch_timer := $WeaponSwitchTimer
@onready
var attack_timer := $AttackTimer
var current_state: State
var inventory: Array[Item]


func _ready() -> void:
	setup()
	attack_timer.timeout.connect($MeleeAttack.end)

func setup() -> void:
	inventory = owner.get_inventory()

	for state_name in states:
		var state := get_node(state_name) as State
		state.finished.connect(set_state)

func set_state(state_name: String) -> void:
	assert(has_node(state_name), '状态机没有 %s 状态！' % state_name)

	if state_name == 'MeleeAttack':
		if attack_timer.is_stopped():
			attack_timer.start()
		else:
			return
	var state = get_node(state_name)
	if current_state != state:
		state.start()
		current_state = state

func run() -> void:
	current_state.run()
	if Input.is_action_just_pressed('with_rifle') and is_instance_valid(inventory[PlayerInventory.EquipmentType.MAIN_WEAPON]):
		switch_weapon(WeaponState.MAIN_WEAPON)
	elif Input.is_action_just_pressed('with_pistol') and is_instance_valid(inventory[PlayerInventory.EquipmentType.PISTOL]):
		switch_weapon(WeaponState.PISTOL)
	elif Input.is_action_just_pressed('with_melee'):
		switch_weapon(WeaponState.MELEE_WEAPON)
	elif InputMap.has_action('weapon_cycle') and Input.is_action_just_pressed('weapon_cycle'):
		cycle_weapon(true)

func cycle_weapon(forward: bool = true) -> void:
	var available: Array[int] = [WeaponState.MELEE_WEAPON]
	if is_instance_valid(inventory[PlayerInventory.EquipmentType.PISTOL]):
		available.append(WeaponState.PISTOL)
	if is_instance_valid(inventory[PlayerInventory.EquipmentType.MAIN_WEAPON]):
		available.append(WeaponState.MAIN_WEAPON)
	if available.size() <= 1:
		return
	var cur_idx := available.find(owner.weapon_state)
	if cur_idx == -1:
		cur_idx = 0
	var next_idx: int
	if forward:
		next_idx = (cur_idx + 1) % available.size()
	else:
		next_idx = (cur_idx - 1 + available.size()) % available.size()
	switch_weapon(available[next_idx])

func switch_weapon(weapon: int, force: bool = false) -> void:
	if force or weapon_switch_timer.is_stopped():
		if not force:
			weapon_switch_timer.start()
		if owner.has_method("cancel_reload") and "is_reloading" in owner and owner.is_reloading:
			owner.cancel_reload()
		owner.weapon_state = weapon
		owner.animation_tree.set('parameters/Idle/blend_position', weapon)
		owner.animation_tree.set('parameters/Run/WeaponState/blend_position', weapon)
		owner.animation_tree.set('parameters/Idle/%d/blend_position' % weapon, owner.last_direction)
		if weapon != WeaponState.MELEE_WEAPON:
			owner.animation_tree.set('parameters/Aim/blend_position', weapon)
		if owner.is_moving():
			owner.animation_tree.set('parameters/Run/Seek/seek_position', owner.playback.get_current_play_position())
		if owner.has_method("update_weapon_hud"):
			owner.update_weapon_hud()
