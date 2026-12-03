class_name ChopInteraction
extends InteractionArea


func _on_interact() -> void:
	var tree := owner as ChoppableTree
	if not tree:
		return
	var chop_power: int = 1
	var player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and "inventory" in player and is_instance_valid(player.inventory):
		var melee_w = player.inventory.equipment_slots[PlayerInventory.EquipmentType.MELEE_WEAPON]
		if is_instance_valid(melee_w) and melee_w.get_item_id() == 155: # Splitting Axe bonus
			chop_power = 2
	tree.chop(chop_power)
	if tree.is_felled():
		enabled = false
