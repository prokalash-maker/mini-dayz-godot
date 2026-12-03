extends TextureRect


@onready
var options_ui := %Options
@onready
var button := %Button


func set_active(ui_id: int, g_position: Vector2, title: StringName, options: Array[ItemActionTable.ItemAction]) -> void:
	for c in options_ui.get_children():
		if c.is_in_group('menu_options'):
			c.queue_free()
	%Label.text = title
	var first_btn: Button = null
	for option in options:
		var btn := self.button.duplicate() as Button
		btn.pressed.connect(func() -> void:
			visible = false
			option.action.call()
		)
		btn.get_child(0).text = option.name
		btn.visible = true
		btn.focus_mode = Control.FOCUS_ALL
		btn.add_to_group('menu_options')
		options_ui.add_child(btn)
		if first_btn == null:
			first_btn = btn
	visible = true
	if first_btn:
		first_btn.call_deferred("grab_focus")
	var vp_size := get_viewport_rect().size
	var target_pos := g_position
	if target_pos.x + size.x > vp_size.x:
		target_pos.x = maxf(10.0, vp_size.x - size.x - 10.0)
	if target_pos.y + size.y > vp_size.y:
		target_pos.y = maxf(10.0, vp_size.y - size.y - 10.0)
	global_position = target_pos
	set_meta('ui_id', ui_id)
