extends Node

func _ready() -> void:
	print("--- TESTING ANIMATIONS FOR ALL DIRECTIONS ---")
	var z_scene: PackedScene = load("res://scenes/ai/zombie.tscn")
	var z = z_scene.instantiate()
	add_child(z)
	
	var b_scene: PackedScene = load("res://scenes/ai/bandit.tscn")
	var b = b_scene.instantiate()
	add_child(b)
	
	var dirs := [
		{"name": "DOWN", "vec": Vector2.DOWN},
		{"name": "UP", "vec": Vector2.UP},
		{"name": "RIGHT", "vec": Vector2.RIGHT},
		{"name": "LEFT", "vec": Vector2.LEFT}
	]
	
	for d in dirs:
		z.facing_direction = d["vec"]
		z.velocity = d["vec"] * 50.0
		b.facing_direction = d["vec"]
		b.velocity = d["vec"] * 50.0
		
		z._animate(0.05)
		b._animate(0.05)
		
		print("DIR %s: Z frame=%d (row %d, col %d), B frame=%d (row %d, col %d)" % [
			d["name"], z.sprite.frame, int(z.sprite.frame / 4), z.sprite.frame % 4,
			b.sprite.frame, int(b.sprite.frame / 4), b.sprite.frame % 4
		])
	
	# Test Attack animation
	print("\n--- TESTING ATTACK ANIMATION ---")
	for d in dirs:
		z.facing_direction = d["vec"]
		z.attack_anim_timer = 0.2
		b.facing_direction = d["vec"]
		b.set_state(BaseAI.AIState.ATTACK)
		
		z._animate(0.016)
		b._animate(0.016)
		
		print("ATK %s: Z frame=%d (row %d, col %d), B frame=%d (row %d, col %d, w_frame=%d)" % [
			d["name"], z.sprite.frame, int(z.sprite.frame / 4), z.sprite.frame % 4,
			b.sprite.frame, int(b.sprite.frame / 4), b.sprite.frame % 4,
			b.weapon_sprite.frame if b.weapon_sprite else -1
		])
		
	get_tree().quit(0)
