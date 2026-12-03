extends Node

func _ready() -> void:
	print("--- TESTING BANDIT WEAPON VISUALS & HAND DISPLAY ---")
	
	var bandit_scene: PackedScene = load("res://scenes/ai/bandit.tscn")
	assert(bandit_scene != null, "Bandit scene must load successfully")
	
	var weapon_configs := [
		{"type": BanditAI.BanditWeaponType.PISTOL, "expected_vframes": 7, "name": "Pistol"},
		{"type": BanditAI.BanditWeaponType.SHOTGUN, "expected_vframes": 16, "name": "Shotgun"},
		{"type": BanditAI.BanditWeaponType.RIFLE, "expected_vframes": 16, "name": "Rifle"},
		{"type": BanditAI.BanditWeaponType.MELEE, "expected_vframes": 17, "name": "Melee"}
	]
	
	for cfg in weapon_configs:
		var bandit: BanditAI = bandit_scene.instantiate()
		bandit.weapon_type = cfg["type"]
		add_child(bandit)
		
		# Check WeaponSprite node
		var w_sprite: Sprite2D = bandit.weapon_sprite
		assert(is_instance_valid(w_sprite), "Bandit must have a valid weapon_sprite: " + cfg["name"])
		assert(w_sprite.texture != null, "Weapon sprite texture must not be null: " + cfg["name"])
		assert(w_sprite.hframes == 4, "Weapon sprite hframes must be 4: " + cfg["name"])
		assert(w_sprite.vframes == cfg["expected_vframes"], "Weapon sprite vframes must match weapon type: " + cfg["name"])
		assert(w_sprite.visible, "Weapon sprite must be visible while alive: " + cfg["name"])
		
		# Test idle frame
		bandit.velocity = Vector2.ZERO
		bandit._animate(0.016)
		assert(w_sprite.frame >= 0, "Idle weapon frame must be non-negative: " + cfg["name"])
		
		# Test run frame
		bandit.velocity = Vector2(50, 0) # moving right
		bandit._animate(0.1)
		assert(w_sprite.frame >= 0, "Moving weapon frame must be non-negative: " + cfg["name"])
		
		# Test attack/aim frame
		bandit.set_state(BaseAI.AIState.ATTACK)
		bandit._animate(0.016)
		assert(w_sprite.frame >= 0, "Attacking weapon frame must be non-negative: " + cfg["name"])
		
		# Test death behavior
		bandit._on_death()
		assert(not w_sprite.visible, "Weapon sprite must be hidden on death (weapon is dropped): " + cfg["name"])
		
		print("PASSED bandit weapon config: %s (vframes=%d, texture=%s)" % [
			cfg["name"], w_sprite.vframes, w_sprite.texture.resource_path.get_file()
		])
		bandit.queue_free()
		
	print("\nPASS: ALL BANDITS VISUALLY HOLD AND DISPLAY THEIR EQUIPPED WEAPON!")
	get_tree().quit(0)
