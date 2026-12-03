extends Control

class_name HUD

## HUD: Authentic Mini DayZ Heads-Up Display.
## Displays status vitals (Blood, Food, Water, Temp), status icons,
## day/night wooden time banner, interaction prompt, and equipped weapon/ammo counter.

# Vitals bars
@onready var health_bar: ProgressBar = %HealthBar
@onready var hunger_bar: ProgressBar = %HungerBar
@onready var thirst_bar: ProgressBar = %ThirstBar
@onready var temp_bar: ProgressBar = %TempBar
@onready var stamina_bar: ProgressBar = %StaminaBar

# Screen Vignettes
@onready var blood_vignette: ColorRect = %BloodVignette
@onready var frost_vignette: ColorRect = %FrostVignette
@onready var toxic_vignette: ColorRect = %ToxicVignette

# Status effect icons
@onready var icon_bleeding: TextureRect = %IconBleeding
@onready var icon_sick: TextureRect = %IconSick
@onready var icon_starving: TextureRect = %IconStarving
@onready var icon_thirsty: TextureRect = %IconThirsty
@onready var icon_cold: TextureRect = %IconCold
@onready var icon_regen: TextureRect = %IconRegen

# Time banner
@onready var time_label: Label = %TimeLabel
@onready var day_label: Label = %DayLabel

# Interaction Prompt
@onready var prompt_label: Label = %PromptLabel

# Weapon & Ammo
@onready var weapon_label: Label = %WeaponLabel
@onready var ammo_label: Label = %AmmoLabel

# Buttons
@onready var inv_btn: Button = %InvBtn
@onready var perks_btn: Button = %PerksBtn
@onready var map_btn: Button = %MapBtn
@onready var menu_btn: Button = %MenuBtn

# Current values cache
var _current_health := 100.0
var _max_health := 100.0
var _current_hunger := 100.0
var _current_thirst := 100.0
var _current_temp := 100.0
var _current_stamina := 100.0
var _max_stamina := 100.0
var _is_bleeding := false
var _is_sick := false
var _is_shivering := false

var _blink_timer := 0.0
var _toast_label: Label = null
var _toast_timer: float = 0.0
var _player_ref: WeakRef = null

func _ready() -> void:
	# Hide status warnings by default
	if icon_bleeding: icon_bleeding.visible = false
	if icon_sick: icon_sick.visible = false
	if icon_starving: icon_starving.visible = false
	if icon_thirsty: icon_thirsty.visible = false
	if icon_cold: icon_cold.visible = false
	if icon_regen: icon_regen.visible = false
	if prompt_label: prompt_label.text = ""
	_setup_toast_label()
	
	# Connect to EventBus
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.player_hunger_changed.connect(_on_hunger_changed)
	EventBus.player_thirst_changed.connect(_on_thirst_changed)
	EventBus.player_temperature_changed.connect(_on_temp_changed)
	EventBus.player_stamina_changed.connect(_on_stamina_changed)
	EventBus.player_shivering_changed.connect(_on_shivering_changed)
	EventBus.player_bleeding_changed.connect(_on_bleeding_changed)
	EventBus.player_sick_changed.connect(_on_sick_changed)
	EventBus.time_updated.connect(_on_time_updated)
	EventBus.interaction_prompt_updated.connect(_on_prompt_updated)
	EventBus.status_message_announced.connect(_on_status_message_announced)
	EventBus.weapon_ammo_changed.connect(_on_ammo_changed)
	EventBus.player_reload_started.connect(_on_reload_started)
	EventBus.player_reload_progress.connect(_on_reload_progress)
	EventBus.player_reload_finished.connect(_on_reload_finished)
	EventBus.player_reload_canceled.connect(_on_reload_canceled)
	EventBus.weapon_jammed.connect(_on_weapon_jammed)
	
	if inv_btn:
		inv_btn.pressed.connect(_on_inv_btn_pressed)
	if perks_btn:
		perks_btn.pressed.connect(_on_perks_btn_pressed)
	if map_btn:
		map_btn.pressed.connect(_on_map_btn_pressed)
	if menu_btn:
		menu_btn.pressed.connect(_on_menu_btn_pressed)
	
	_update_button_prompts()
	if is_instance_valid(PlatformManager):
		PlatformManager.input_device_changed.connect(_on_input_device_changed)
	
	# Initial status values
	_on_health_changed(100.0, 100.0)
	_on_hunger_changed(100.0, 100.0)
	_on_thirst_changed(100.0, 100.0)
	_on_temp_changed(100.0, 100.0)
	_on_stamina_changed(100.0, 100.0)

func _exit_tree() -> void:
	if EventBus.player_spawned.is_connected(_on_player_spawned):
		EventBus.player_spawned.disconnect(_on_player_spawned)
	if EventBus.player_health_changed.is_connected(_on_health_changed):
		EventBus.player_health_changed.disconnect(_on_health_changed)
	if EventBus.player_hunger_changed.is_connected(_on_hunger_changed):
		EventBus.player_hunger_changed.disconnect(_on_hunger_changed)
	if EventBus.player_thirst_changed.is_connected(_on_thirst_changed):
		EventBus.player_thirst_changed.disconnect(_on_thirst_changed)
	if EventBus.player_temperature_changed.is_connected(_on_temp_changed):
		EventBus.player_temperature_changed.disconnect(_on_temp_changed)
	if EventBus.player_stamina_changed.is_connected(_on_stamina_changed):
		EventBus.player_stamina_changed.disconnect(_on_stamina_changed)
	if EventBus.player_shivering_changed.is_connected(_on_shivering_changed):
		EventBus.player_shivering_changed.disconnect(_on_shivering_changed)
	if EventBus.player_bleeding_changed.is_connected(_on_bleeding_changed):
		EventBus.player_bleeding_changed.disconnect(_on_bleeding_changed)
	if EventBus.player_sick_changed.is_connected(_on_sick_changed):
		EventBus.player_sick_changed.disconnect(_on_sick_changed)
	if EventBus.time_updated.is_connected(_on_time_updated):
		EventBus.time_updated.disconnect(_on_time_updated)
	if EventBus.interaction_prompt_updated.is_connected(_on_prompt_updated):
		EventBus.interaction_prompt_updated.disconnect(_on_prompt_updated)
	if EventBus.status_message_announced.is_connected(_on_status_message_announced):
		EventBus.status_message_announced.disconnect(_on_status_message_announced)
	if EventBus.weapon_ammo_changed.is_connected(_on_ammo_changed):
		EventBus.weapon_ammo_changed.disconnect(_on_ammo_changed)
	if EventBus.player_reload_started.is_connected(_on_reload_started):
		EventBus.player_reload_started.disconnect(_on_reload_started)
	if EventBus.player_reload_progress.is_connected(_on_reload_progress):
		EventBus.player_reload_progress.disconnect(_on_reload_progress)
	if EventBus.player_reload_finished.is_connected(_on_reload_finished):
		EventBus.player_reload_finished.disconnect(_on_reload_finished)
	if EventBus.player_reload_canceled.is_connected(_on_reload_canceled):
		EventBus.player_reload_canceled.disconnect(_on_reload_canceled)
	if EventBus.weapon_jammed.is_connected(_on_weapon_jammed):
		EventBus.weapon_jammed.disconnect(_on_weapon_jammed)
	if has_node("/root/PlatformManager") and PlatformManager.input_device_changed.is_connected(_on_input_device_changed):
		PlatformManager.input_device_changed.disconnect(_on_input_device_changed)

func _setup_toast_label() -> void:
	_toast_label = Label.new()
	_toast_label.name = "StatusToastLabel"
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.anchor_left = 0.15
	_toast_label.anchor_right = 0.85
	_toast_label.anchor_top = 0.11
	_toast_label.anchor_bottom = 0.18
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55, 1.0))
	_toast_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_toast_label.add_theme_constant_override("shadow_offset_x", 1)
	_toast_label.add_theme_constant_override("shadow_offset_y", 1)
	var f: Font = load("res://asset/fonts/minidayz.ttf") as Font
	if f:
		_toast_label.add_theme_font_override("font", f)
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.visible = false
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_label)

func _on_player_spawned(p: CharacterBody2D) -> void:
	_player_ref = weakref(p) if is_instance_valid(p) else null

func _on_inv_btn_pressed() -> void:
	EventBus.toggle_inventory.emit()

func _on_perks_btn_pressed() -> void:
	EventBus.toggle_perks.emit()

func _on_map_btn_pressed() -> void:
	EventBus.toggle_minimap.emit()

func _on_menu_btn_pressed() -> void:
	EventBus.toggle_pause_menu.emit()

func _on_input_device_changed(_dev: String) -> void:
	_update_button_prompts()

func _on_status_message_announced(msg: String) -> void:
	if is_instance_valid(_toast_label):
		_toast_label.text = msg
		_toast_label.modulate.a = 1.0
		_toast_label.visible = not msg.is_empty()
		_toast_timer = 3.5

func _update_button_prompts() -> void:
	if not is_instance_valid(PlatformManager):
		return
	if inv_btn:
		inv_btn.text = "INV " + PlatformManager.get_action_prompt("inventory")
	if perks_btn:
		perks_btn.text = "PERKS " + PlatformManager.get_action_prompt("perks")
	if map_btn:
		map_btn.text = "MAP " + PlatformManager.get_action_prompt("minimap")
	if menu_btn:
		menu_btn.text = "MENU " + PlatformManager.get_action_prompt("pause")

func _process(delta: float) -> void:
	if _toast_timer > 0.0 and is_instance_valid(_toast_label):
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false
		elif _toast_timer < 0.7:
			_toast_label.modulate.a = clampf(_toast_timer / 0.7, 0.0, 1.0)
	_blink_timer += delta * 3.0
	var blink := fmod(_blink_timer, 2.0) > 0.8
	
	# Bleeding icon blinks when active
	if icon_bleeding and _is_bleeding:
		icon_bleeding.visible = blink
	
	# Starving / Thirsty / Cold indicators
	if icon_starving:
		icon_starving.visible = _current_hunger <= 15.0
	if icon_thirsty:
		icon_thirsty.visible = _current_thirst <= 15.0
	if icon_cold:
		icon_cold.visible = _current_temp <= 25.0 or _is_shivering
		
	# Regeneration active when fed & hydrated and not sick/bleeding
	if icon_regen:
		var can_regen := (_current_hunger >= 80.0 and _current_thirst >= 80.0 and not _is_bleeding and not _is_sick and _current_health < _max_health)
		icon_regen.visible = can_regen

	# Screen Vignette Shaders
	if is_instance_valid(blood_vignette) and blood_vignette.material is ShaderMaterial:
		var target_blood_intensity := 0.0
		if _current_health < 35.0:
			var low_ratio := (35.0 - _current_health) / 35.0
			target_blood_intensity = low_ratio * (0.6 + 0.3 * sin(_blink_timer * 4.0))
		elif _is_bleeding:
			target_blood_intensity = 0.35 + 0.20 * sin(_blink_timer * 5.0)
		blood_vignette.material.set_shader_parameter("intensity", target_blood_intensity)
		blood_vignette.visible = target_blood_intensity > 0.01

	if is_instance_valid(frost_vignette) and frost_vignette.material is ShaderMaterial:
		var target_frost_intensity := 0.0
		if _current_temp < 25.0:
			var cold_ratio := (25.0 - _current_temp) / 25.0
			target_frost_intensity = cold_ratio * (0.7 + 0.15 * sin(_blink_timer * 3.0))
		frost_vignette.material.set_shader_parameter("intensity", target_frost_intensity)
		frost_vignette.visible = target_frost_intensity > 0.01

	if is_instance_valid(toxic_vignette) and toxic_vignette.material is ShaderMaterial:
		var target_toxic_intensity := 0.0
		if _is_sick:
			target_toxic_intensity = 0.45 + 0.15 * sin(_blink_timer * 2.5)
		toxic_vignette.material.set_shader_parameter("intensity", target_toxic_intensity)
		toxic_vignette.visible = target_toxic_intensity > 0.01

func _on_stamina_changed(current: float, max_val: float) -> void:
	_current_stamina = current
	_max_stamina = max_val
	if stamina_bar:
		stamina_bar.max_value = max_val
		stamina_bar.value = current

func _on_shivering_changed(is_shivering: bool) -> void:
	_is_shivering = is_shivering

func _on_health_changed(current: float, max_val: float) -> void:
	_current_health = current
	_max_health = max_val
	if health_bar:
		health_bar.max_value = max_val
		health_bar.value = current

func _on_hunger_changed(current: float, max_val: float) -> void:
	_current_hunger = current
	if hunger_bar:
		hunger_bar.max_value = max_val
		hunger_bar.value = current

func _on_thirst_changed(current: float, max_val: float) -> void:
	_current_thirst = current
	if thirst_bar:
		thirst_bar.max_value = max_val
		thirst_bar.value = current

func _on_temp_changed(current: float, max_val: float) -> void:
	_current_temp = current
	if temp_bar:
		temp_bar.max_value = max_val
		temp_bar.value = current

func _on_bleeding_changed(is_bleeding: bool) -> void:
	_is_bleeding = is_bleeding
	if icon_bleeding:
		icon_bleeding.visible = is_bleeding

func _on_sick_changed(is_sick: bool) -> void:
	_is_sick = is_sick
	if icon_sick:
		icon_sick.visible = is_sick

func _on_time_updated(norm: float, hours: int, minutes: int) -> void:
	if time_label:
		time_label.text = "%02d:%02d" % [hours, minutes]
	if day_label:
		day_label.text = "DAY %d" % [GameState.days_survived + 1]

func _on_prompt_updated(prompt_text: String) -> void:
	if prompt_label:
		prompt_label.text = prompt_text

func _on_ammo_changed(weapon_name: String, current_ammo: int, max_ammo: int) -> void:
	if weapon_label:
		weapon_label.text = weapon_name
	if ammo_label:
		if max_ammo > 0:
			ammo_label.text = "%d / %d" % [current_ammo, max_ammo]
		else:
			ammo_label.text = ""

func _on_reload_started(_duration: float) -> void:
	if ammo_label:
		ammo_label.text = "RELOAD (0%)"

func _on_reload_progress(progress: float) -> void:
	if ammo_label:
		ammo_label.text = "RELOAD (%d%%)" % int(progress * 100.0)

func _on_reload_finished() -> void:
	_refresh_weapon_hud()

func _on_reload_canceled() -> void:
	_refresh_weapon_hud()

func _refresh_weapon_hud() -> void:
	var p: Object = _player_ref.get_ref() if _player_ref != null else null
	if not is_instance_valid(p) and get_tree():
		p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and p.has_method("update_weapon_hud"):
		p.update_weapon_hud()
	elif ammo_label:
		ammo_label.text = ""

func _on_weapon_jammed(_weapon_name: String) -> void:
	if ammo_label:
		ammo_label.text = "JAMMED [R]"
