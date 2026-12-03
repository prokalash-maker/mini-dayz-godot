extends CanvasLayer

class_name TradeModal

## TradeModal: Barter Trading UI with friendly survivors in Mini DayZ.
## Allows exchanging surplus ammunition, rations, and medical supplies
## for weapon optics, cleaning kits, and agricultural seeds.

signal trade_completed(give_id: int, receive_id: int)
signal modal_closed

@onready var control: Control = $Control
@onready var title_label: Label = %TitleLabel
@onready var survivor_label: Label = %SurvivorLabel
@onready var trades_vbox: VBoxContainer = %TradesVBox
@onready var close_btn: Button = %CloseButton
@onready var status_msg_label: Label = %StatusMsgLabel

var current_survivor: Node2D = null
var current_player: CharacterBody2D = null
var trade_offers: Array = []

func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_E)):
		close()
		get_viewport().set_input_as_handled()

func open_trade(survivor: Node2D, player: CharacterBody2D) -> void:
	current_survivor = survivor
	current_player = player
	
	if "trade_offers" in survivor:
		trade_offers = survivor.trade_offers
	else:
		trade_offers = []
		
	var s_name := "Friendly Survivor"
	if "entity_name" in survivor:
		s_name = survivor.entity_name
	survivor_label.text = "SURVIVOR OUTPOST: %s" % s_name.to_upper()
	status_msg_label.text = "Select a barter trade below to exchange resources."
	
	visible = true
	_refresh_trade_rows()
	
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_PAD_OPEN)

func close() -> void:
	visible = false
	current_survivor = null
	current_player = null
	modal_closed.emit()
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_PAD_PAGE)

func _get_player_item_count(item_id: int) -> int:
	if not is_instance_valid(current_player) or not ("inventory" in current_player) or not is_instance_valid(current_player.inventory):
		return 0
	var inv = current_player.inventory
	var total := 0
	for slot_item in inv.equipment_slots:
		if is_instance_valid(slot_item):
			if slot_item.get_item_id() == item_id:
				if slot_item is NumberItem:
					total += slot_item.number
				else:
					total += 1
			if slot_item is Gear:
				for sub in (slot_item as Gear).slots:
					if is_instance_valid(sub) and (sub as Item).get_item_id() == item_id:
						if sub is NumberItem:
							total += sub.number
						else:
							total += 1
	return total

func _refresh_trade_rows() -> void:
	for c in trades_vbox.get_children():
		c.queue_free()
		
	var font := load("res://asset/fonts/minidayz.ttf") as Font
	
	for i in range(trade_offers.size()):
		var offer: Dictionary = trade_offers[i]
		var give_id: int = offer.get("give_id", 0)
		var give_name: String = offer.get("give_name", "Item")
		var give_count: int = offer.get("give_count", 1)
		var receive_id: int = offer.get("receive_id", 0)
		var receive_name: String = offer.get("receive_name", "Item")
		var receive_count: int = offer.get("receive_count", 1)
		var trades_left: int = offer.get("trades_left", 1)
		
		var player_has: int = _get_player_item_count(give_id)
		var can_afford: bool = (player_has >= give_count) and (trades_left > 0)
		
		# Trade card row panel
		var panel := PanelContainer.new()
		var p_style := StyleBoxFlat.new()
		p_style.bg_color = Color(0.12, 0.14, 0.18, 0.9)
		p_style.border_width_left = 1
		p_style.border_width_top = 1
		p_style.border_width_right = 1
		p_style.border_width_bottom = 1
		p_style.border_color = Color(0.35, 0.38, 0.42, 0.7)
		p_style.set_corner_radius_all(3)
		panel.add_theme_stylebox_override("panel", p_style)
		
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		panel.add_child(hbox)
		
		# Give Label
		var give_lbl := Label.new()
		give_lbl.add_theme_font_override("font", font)
		give_lbl.add_theme_font_size_override("font_size", 12)
		give_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if player_has >= give_count:
			give_lbl.add_theme_color_override("font_color", Color(0.4, 0.95, 0.4))
		else:
			give_lbl.add_theme_color_override("font_color", Color(0.9, 0.4, 0.4))
		give_lbl.text = "GIVE: %dx %s (%d owned)" % [give_count, give_name, player_has]
		hbox.add_child(give_lbl)
		
		# Arrow
		var arrow_lbl := Label.new()
		arrow_lbl.add_theme_font_override("font", font)
		arrow_lbl.add_theme_font_size_override("font_size", 12)
		arrow_lbl.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
		arrow_lbl.text = "===>"
		hbox.add_child(arrow_lbl)
		
		# Receive Label
		var recv_lbl := Label.new()
		recv_lbl.add_theme_font_override("font", font)
		recv_lbl.add_theme_font_size_override("font_size", 12)
		recv_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recv_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.3))
		recv_lbl.text = "RECEIVE: %dx %s" % [receive_count, receive_name]
		hbox.add_child(recv_lbl)
		
		# Trade Button
		var trade_btn := Button.new()
		trade_btn.add_theme_font_override("font", font)
		trade_btn.add_theme_font_size_override("font_size", 11)
		trade_btn.custom_minimum_size = Vector2(85, 30)
		
		var btn_style := StyleBoxFlat.new()
		btn_style.bg_color = Color(0.2, 0.25, 0.32, 0.95) if can_afford else Color(0.12, 0.12, 0.14, 0.8)
		btn_style.border_width_left = 1
		btn_style.border_width_top = 1
		btn_style.border_width_right = 1
		btn_style.border_width_bottom = 1
		btn_style.border_color = Color(0.5, 0.55, 0.6) if can_afford else Color(0.25, 0.25, 0.25)
		btn_style.set_corner_radius_all(3)
		trade_btn.add_theme_stylebox_override("normal", btn_style)
		
		if trades_left <= 0:
			trade_btn.text = "OUT OF STOCK"
			trade_btn.disabled = true
		else:
			trade_btn.text = "TRADE"
			trade_btn.disabled = not can_afford
			
		trade_btn.pressed.connect(_on_trade_pressed.bind(i))
		hbox.add_child(trade_btn)
		
		trades_vbox.add_child(panel)

func _on_trade_pressed(offer_index: int) -> void:
	if offer_index < 0 or offer_index >= trade_offers.size():
		return
	var offer: Dictionary = trade_offers[offer_index]
	var give_id: int = offer.get("give_id", 0)
	var give_name: String = offer.get("give_name", "Item")
	var give_count: int = offer.get("give_count", 1)
	var receive_id: int = offer.get("receive_id", 0)
	var receive_name: String = offer.get("receive_name", "Item")
	var receive_count: int = offer.get("receive_count", 1)
	var trades_left: int = offer.get("trades_left", 1)
	
	if trades_left <= 0:
		return
		
	var player_has: int = _get_player_item_count(give_id)
	if player_has < give_count:
		status_msg_label.text = "Cannot trade: insufficient %s!" % give_name
		return
		
	# Consume items from player
	if not is_instance_valid(current_player) or not ("inventory" in current_player) or not is_instance_valid(current_player.inventory):
		status_msg_label.text = "No valid player inventory!"
		return

	current_player.inventory.consume_item(give_id, give_count)
	
	var sample_item: Item = ItemCreator.create_item_from_id(receive_id)
	if not is_instance_valid(sample_item):
		status_msg_label.text = "Trade item unavailable!"
		return
	if sample_item is NumberItem:
		sample_item.number = receive_count
		var put_ok: bool = current_player.inventory.put_to_inventory(sample_item, false)
		if not put_ok:
			sample_item.global_position = current_player.global_position + Vector2(randf_range(-16, 16), 16)
			current_player.get_parent().add_child.call_deferred(sample_item)
			status_msg_label.text = "Inventory full! %s dropped on ground." % receive_name
		else:
			status_msg_label.text = "Barter successful: Traded for %dx %s!" % [receive_count, receive_name]
	else:
		var any_dropped: bool = false
		for n in range(receive_count):
			var item_inst: Item = sample_item if n == 0 else ItemCreator.create_item_from_id(receive_id)
			if not is_instance_valid(item_inst):
				continue
			if not current_player.inventory.put_to_inventory(item_inst, false):
				item_inst.global_position = current_player.global_position + Vector2(randf_range(-16, 16), 16)
				current_player.get_parent().add_child.call_deferred(item_inst)
				any_dropped = true
		status_msg_label.text = ("Inventory full! %s dropped on ground." % receive_name) if any_dropped else ("Barter successful: Traded for %dx %s!" % [receive_count, receive_name])
		
	current_player.inventory.update_inventory_ui()
	offer["trades_left"] = trades_left - 1
	trade_completed.emit(give_id, receive_id)
	
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_PAD_PAGE)
		
	EventBus.status_message_announced.emit("Traded %dx %s for %dx %s with survivor." % [give_count, give_name, receive_count, receive_name])
	_refresh_trade_rows()
