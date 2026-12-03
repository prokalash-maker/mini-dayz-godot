extends Area2D


var detectable_list: Array[InteractionArea]
@onready
var timer := $Timer
@onready
var interaction_area := $InteractionArea
var inventory: PlayerInventory
var _last_prompt: String = ""

func _ready():
	area_entered.connect(func(area):
		if area is InteractionArea:
			detectable_list.append(area)
	)
	area_exited.connect(func(area):
		if area is InteractionArea:
			detectable_list.erase(area)
	)
	timer.timeout.connect(func():
		detectable_list = detectable_list.filter(func(a): return is_instance_valid(a))
		detectable_list.sort_custom(func(a1, a2):
			return global_position.distance_to(a1.global_position) < global_position.distance_to(a2.global_position)
		)
	)
	timer.start()
	
	interaction_area.area_entered.connect(func(area):
		if not is_instance_valid(area):
			return
		if owner and "target_position" in owner and owner.target_position != Vector2.ZERO:
			owner.target_position = Vector2.ZERO
	)

func _get_item_from_area(area: Variant) -> Item:
	if not is_instance_valid(area):
		return null
	if area is Node:
		if (area as Object) is Item:
			return area as Item
		if area.has_meta("item") and is_instance_valid(area.get_meta("item")):
			return area.get_meta("item") as Item
		if is_instance_valid(area.owner) and (area.owner as Object) is Item:
			return area.owner as Item
		var p: Node = area.get_parent()
		if is_instance_valid(p) and (p as Object) is Item:
			return p as Item
	return null

func get_interactable_list() -> Array[Area2D]:
	return interaction_area.get_overlapping_areas().filter(func(area):
		return is_instance_valid(area) and area is InteractionArea and area.can_interact()
	)

func _unhandled_input(event: InputEvent):
	if event.is_action_pressed("interact"):
		var areas := get_interactable_list()
		if not areas.is_empty():
			# Prioritize nearest interactable
			areas.sort_custom(func(a1, a2):
				return global_position.distance_to(a1.global_position) < global_position.distance_to(a2.global_position)
			)
			var interactable := areas.front() as InteractionArea
			var item := _get_item_from_area(interactable)
			if item and is_instance_valid(inventory):
				var picked: bool = inventory.put_to_inventory(item)
				if not picked:
					EventBus.interaction_prompt_updated.emit("Inventory is Full!")
				get_viewport().set_input_as_handled()
				return
			if is_instance_valid(interactable):
				interactable.interact()
				get_viewport().set_input_as_handled()
				return
		
		# If none in interaction range, walk toward nearest detectable
		detectable_list = detectable_list.filter(func(a): return is_instance_valid(a))
		if not detectable_list.is_empty():
			var target = detectable_list.front()
			if is_instance_valid(target) and owner:
				owner.target_position = target.global_position

func _emit_prompt_if_changed(text: String) -> void:
	if text != _last_prompt:
		_last_prompt = text
		EventBus.interaction_prompt_updated.emit(text)

func _process(_delta: float) -> void:
	var areas := get_interactable_list()
	if not areas.is_empty():
		areas.sort_custom(func(a1, a2):
			return global_position.distance_to(a1.global_position) < global_position.distance_to(a2.global_position)
		)
		var prompt_btn := PlatformManager.get_action_prompt("interact") if is_instance_valid(PlatformManager) else "[E]"
		var interactable := areas.front() as InteractionArea
		var item := _get_item_from_area(interactable)
		if item:
			var item_name := item.get_item_name()
			_emit_prompt_if_changed(prompt_btn + " Pick up " + str(item_name))
		elif interactable is SearchableInteraction:
			_emit_prompt_if_changed(prompt_btn + " Search Car Trunk")
		elif interactable.has_meta("siphon_vehicle"):
			_emit_prompt_if_changed(prompt_btn + " Siphon Gasoline")
		elif interactable is ChopInteraction:
			_emit_prompt_if_changed(prompt_btn + " Chop Tree")
		elif interactable is ForageInteraction:
			_emit_prompt_if_changed(prompt_btn + " Forage Berries")
		elif interactable is BoatInteraction:
			_emit_prompt_if_changed(prompt_btn + " Evacuation Boat")
		elif interactable.get_parent() is Door:
			var door = interactable.get_parent() as Door
			if door.is_barricaded:
				_emit_prompt_if_changed(prompt_btn + " Dismantle Door Barricade (%d HP)" % int(door.barricade_hp))
			else:
				var has_planks: bool = false
				if is_instance_valid(inventory) and inventory.has_item(15):
					has_planks = true
				if has_planks and not door.is_opened:
					_emit_prompt_if_changed(prompt_btn + " Open Door | [Wood Piles in bag to Fortify]")
				else:
					_emit_prompt_if_changed(prompt_btn + " " + ("Close Door" if door.is_opened else "Open Door"))
		else:
			_emit_prompt_if_changed(prompt_btn + " Interact")
	else:
		_emit_prompt_if_changed("")
