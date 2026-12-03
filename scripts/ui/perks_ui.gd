extends CanvasLayer

## PerksUI: User Interface for learning survival perks in Mini DayZ
## Allows players to spend earned perk points to unlock permanent survival enhancements.

@onready var container: Control = $Control
@onready var score_label: Label = %ScoreLabel
@onready var points_label: Label = %PointsLabel
@onready var perks_vbox: VBoxContainer = %PerksVBox
@onready var close_btn: Button = %CloseButton

var _perk_cards: Dictionary = {}

func _ready() -> void:
	visible = false
	close_btn.pressed.connect(close)
	
	if has_node("/root/PerkManager"):
		PerkManager.perk_unlocked.connect(_on_perk_unlocked)
		PerkManager.perk_points_changed.connect(_on_points_changed)
		PerkManager.score_changed.connect(_on_score_changed)
		
	if has_node("/root/EventBus"):
		EventBus.toggle_perks.connect(toggle)
			
	_build_perk_list()

func _exit_tree() -> void:
	if has_node("/root/PerkManager"):
		if PerkManager.perk_unlocked.is_connected(_on_perk_unlocked):
			PerkManager.perk_unlocked.disconnect(_on_perk_unlocked)
		if PerkManager.perk_points_changed.is_connected(_on_points_changed):
			PerkManager.perk_points_changed.disconnect(_on_points_changed)
		if PerkManager.score_changed.is_connected(_on_score_changed):
			PerkManager.score_changed.disconnect(_on_score_changed)
	if has_node("/root/EventBus") and EventBus.toggle_perks.is_connected(toggle):
		EventBus.toggle_perks.disconnect(toggle)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_perks") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_P):
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and (event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE)):
		close()
		get_viewport().set_input_as_handled()

func toggle() -> void:
	if visible:
		close()
	else:
		open()

func open() -> void:
	visible = true
	_refresh_ui()
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_PAD_OPEN)

func close() -> void:
	visible = false
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_PAD_PAGE)

func _refresh_ui() -> void:
	if not has_node("/root/PerkManager"):
		return
	score_label.text = "SURVIVAL SCORE: %d" % PerkManager.score
	points_label.text = "AVAILABLE PERK POINTS: %d" % PerkManager.perk_points
	
	for perk_id in _perk_cards.keys():
		var card: Dictionary = _perk_cards[perk_id]
		var btn: Button = card["button"]
		var is_learned: bool = PerkManager.has_perk(perk_id)
		
		if is_learned:
			btn.text = "[ LEARNED ]"
			btn.disabled = true
			btn.modulate = Color(0.4, 0.9, 0.4, 1.0)
		else:
			btn.text = "LEARN (1 pt)"
			btn.disabled = (PerkManager.perk_points <= 0)
			btn.modulate = Color(1.0, 0.9, 0.3, 1.0) if PerkManager.perk_points > 0 else Color(0.6, 0.6, 0.6, 0.8)

func _build_perk_list() -> void:
	if not has_node("/root/PerkManager"):
		return
		
	# Clear existing children
	for child in perks_vbox.get_children():
		child.queue_free()
	_perk_cards.clear()
	
	for perk_id in PerkManager.PERK_DEFINITIONS.keys():
		var def: Dictionary = PerkManager.PERK_DEFINITIONS[perk_id]
		var row := PanelContainer.new()
		
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.14, 0.18, 0.85)
		style.border_width_left = 2
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 1
		style.border_color = Color(0.35, 0.45, 0.35, 0.8)
		style.corner_radius_top_left = 3
		style.corner_radius_top_right = 3
		style.corner_radius_bottom_left = 3
		style.corner_radius_bottom_right = 3
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		row.add_theme_stylebox_override("panel", style)
		
		var hbox := HBoxContainer.new()
		hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
		hbox.add_theme_constant_override("separation", 16)
		row.add_child(hbox)
		
		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info_vbox)
		
		var name_label := Label.new()
		name_label.text = def["name"]
		name_label.add_theme_font_override("font", load("res://asset/fonts/minidayz.ttf"))
		name_label.add_theme_font_size_override("font_size", 16)
		name_label.modulate = Color(1.0, 0.95, 0.8, 1.0)
		info_vbox.add_child(name_label)
		
		var desc_label := Label.new()
		desc_label.text = def["desc"]
		desc_label.add_theme_font_override("font", load("res://asset/fonts/minidayz.ttf"))
		desc_label.add_theme_font_size_override("font_size", 12)
		desc_label.modulate = Color(0.75, 0.75, 0.8, 0.9)
		info_vbox.add_child(desc_label)
		
		var learn_btn := Button.new()
		learn_btn.custom_minimum_size = Vector2(120, 36)
		learn_btn.add_theme_font_override("font", load("res://asset/fonts/minidayz.ttf"))
		learn_btn.add_theme_font_size_override("font_size", 13)
		learn_btn.pressed.connect(func():
			if PerkManager.unlock_perk(perk_id):
				_refresh_ui()
		)
		hbox.add_child(learn_btn)
		
		perks_vbox.add_child(row)
		_perk_cards[perk_id] = {
			"row": row,
			"button": learn_btn
		}
		
	_refresh_ui()

func _on_perk_unlocked(_perk_id: String) -> void:
	_refresh_ui()

func _on_points_changed(_points: int) -> void:
	_refresh_ui()

func _on_score_changed(_score: int) -> void:
	_refresh_ui()
