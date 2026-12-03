extends Control


const SICK_ICON_OFFSET = 15
const NORMAL_RESTORE_ICON_OFFSET = 73
const FAST_RESTORE_ICON_OFFSET = 90


var status: PlayerStatus
var bleeding_tween: Tween
var sick_tween: Tween


func _ready():
	%BleedingIcon.hide()
	%SickIcon.hide()
	bleeding_tween = %HealthPanel.create_tween()
	bleeding_tween.tween_callback(%BleedingIcon.show).set_delay(1)
	bleeding_tween.tween_callback(%BleedingIcon.hide).set_delay(1)
	bleeding_tween.set_loops()
	bleeding_tween.stop()
	
	sick_tween = %HealthPanel.create_tween()
	sick_tween.tween_callback(func() -> void: %SickIcon.texture.region.position.x = 108).set_delay(1)
	sick_tween.tween_callback(func() -> void: %SickIcon.texture.region.position.x = 123).set_delay(1)
	sick_tween.set_loops()
	sick_tween.stop()
	
	# Connect to global EventBus signals
	EventBus.player_health_changed.connect(_on_ev_health_changed)
	EventBus.player_thirst_changed.connect(_on_ev_thirst_changed)
	EventBus.player_hunger_changed.connect(_on_ev_hunger_changed)
	EventBus.player_temperature_changed.connect(_on_ev_temp_changed)
	EventBus.player_bleeding_changed.connect(_on_bleeding_changed)
	EventBus.player_sick_changed.connect(_on_sick_changed)
	
	setup(PlayerStatus)

func _exit_tree() -> void:
	if EventBus.player_health_changed.is_connected(_on_ev_health_changed):
		EventBus.player_health_changed.disconnect(_on_ev_health_changed)
	if EventBus.player_thirst_changed.is_connected(_on_ev_thirst_changed):
		EventBus.player_thirst_changed.disconnect(_on_ev_thirst_changed)
	if EventBus.player_hunger_changed.is_connected(_on_ev_hunger_changed):
		EventBus.player_hunger_changed.disconnect(_on_ev_hunger_changed)
	if EventBus.player_temperature_changed.is_connected(_on_ev_temp_changed):
		EventBus.player_temperature_changed.disconnect(_on_ev_temp_changed)
	if EventBus.player_bleeding_changed.is_connected(_on_bleeding_changed):
		EventBus.player_bleeding_changed.disconnect(_on_bleeding_changed)
	if EventBus.player_sick_changed.is_connected(_on_sick_changed):
		EventBus.player_sick_changed.disconnect(_on_sick_changed)
	if is_instance_valid(status):
		if status.status_changed.is_connected(update_status_ui):
			status.status_changed.disconnect(update_status_ui)
		if status.bleeding_state_changed.is_connected(_on_bleeding_changed):
			status.bleeding_state_changed.disconnect(_on_bleeding_changed)
		if status.sick_state_changed.is_connected(_on_sick_changed):
			status.sick_state_changed.disconnect(_on_sick_changed)
		if status.restore_state_changed.is_connected(_on_restore_state_changed):
			status.restore_state_changed.disconnect(_on_restore_state_changed)

func _on_ev_health_changed(cur: float, _max_v: float) -> void:
	%HealthPanel.set_value(cur)

func _on_ev_thirst_changed(cur: float, _max_v: float) -> void:
	%ThirstPanel.set_value(cur)

func _on_ev_hunger_changed(cur: float, _max_v: float) -> void:
	%HungerPanel.set_value(cur)

func _on_ev_temp_changed(cur: float, _max_v: float) -> void:
	%TemperaturePanel.set_value(cur)

func _on_bleeding_changed(is_bleeding: bool) -> void:
	if is_bleeding:
		bleeding_tween.play()
	else:
		%BleedingIcon.hide()
		bleeding_tween.stop()

func _on_sick_changed(is_sick: bool) -> void:
	if is_sick:
		%SickIcon.show()
		sick_tween.play()
	else:
		%SickIcon.hide()
		sick_tween.stop()

func _on_restore_state_changed(state: int) -> void:
	match state:
		PlayerStatus.NOT_RESTORING:
			%RestoreIcon.hide()
		PlayerStatus.RESTORING:
			%RestoreIcon.show()
			%RestoreIcon.texture.region.position.x = NORMAL_RESTORE_ICON_OFFSET
		PlayerStatus.FAST_RESTORING:
			%RestoreIcon.show()
			%RestoreIcon.texture.region.position.x = FAST_RESTORE_ICON_OFFSET

func setup(p_status: PlayerStatus):
	self.status = p_status
	if not status.status_changed.is_connected(update_status_ui):
		status.status_changed.connect(update_status_ui)
	if not status.bleeding_state_changed.is_connected(_on_bleeding_changed):
		status.bleeding_state_changed.connect(_on_bleeding_changed)
	if not status.sick_state_changed.is_connected(_on_sick_changed):
		status.sick_state_changed.connect(_on_sick_changed)
	if not status.restore_state_changed.is_connected(_on_restore_state_changed):
		status.restore_state_changed.connect(_on_restore_state_changed)

func update_status_ui() -> void:
	%HealthPanel.set_value(status.health)
	%ThirstPanel.set_value(status.thirst)
	%HungerPanel.set_value(status.hunger)
	%TemperaturePanel.set_value(status.temperature)
#	if status.is_bleeding and not bleeding_tween.is_running():
#		bleeding_tween.play()
#	else:
#		sick_tween.stop()
#
#
#	if status.is_sick and not sick_tween.is_running():
#		print('sick')
#		sick_tween.play()
#	elif sick_tween.is_running():
#		sick_tween.stop()
