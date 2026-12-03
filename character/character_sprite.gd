extends Node2D


func set_texture(index: int, item: Item) -> void:
	# Index 0 is Skin (base character sprite) - do not overwrite!
	if index <= 0 or index >= get_child_count():
		return
	var sprite: Sprite2D = get_child(index)
	if is_instance_valid(item) and item.resource and item.resource.texture:
		sprite.texture = item.resource.texture
		sprite.hframes = 4
		sprite.vframes = maxi(1, int(sprite.texture.get_height() / 32))
	else:
		sprite.texture = null
