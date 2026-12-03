extends Node

func _ready() -> void:
	print("--- TESTING ENEMY & NPC SPRITE DIMENSIONS & FRAMES ---")
	
	# Test Zombie Normal variants
	var zombie_scene = load("res://scenes/ai/zombie.tscn")
	for variant in range(1, 9):
		var z = zombie_scene.instantiate()
		z.skin_variant = variant
		add_child(z)
		var s: Sprite2D = z.sprite
		assert(is_instance_valid(s), "Sprite must be valid!")
		var fw: float = float(s.texture.get_width()) / s.hframes
		var fh: float = float(s.texture.get_height()) / s.vframes
		print("Zombie variant %d: tex %dx%d, hframes=%d, vframes=%d -> frame size: %.1fx%.1f" % [
			variant, s.texture.get_width(), s.texture.get_height(), s.hframes, s.vframes, fw, fh
		])
		assert(is_equal_approx(fw, 32.0), "Zombie frame width must be 32!")
		assert(is_equal_approx(fh, 32.0), "Zombie frame height must be 32!")
		z.queue_free()
		
	# Test Screamer
	var screamer = zombie_scene.instantiate()
	screamer.zombie_type = 3 # SCREAMER
	add_child(screamer)
	var sc_s: Sprite2D = screamer.sprite
	var sc_fw: float = float(sc_s.texture.get_width()) / sc_s.hframes
	var sc_fh: float = float(sc_s.texture.get_height()) / sc_s.vframes
	print("Screamer: tex %dx%d, hframes=%d, vframes=%d -> frame size: %.1fx%.1f" % [
		sc_s.texture.get_width(), sc_s.texture.get_height(), sc_s.hframes, sc_s.vframes, sc_fw, sc_fh
	])
	assert(is_equal_approx(sc_fw, 32.0) and is_equal_approx(sc_fh, 32.0), "Screamer frame must be 32x32!")
	screamer.queue_free()
	
	# Test Tank
	var tank = zombie_scene.instantiate()
	tank.zombie_type = 2 # TANK
	add_child(tank)
	var tk_s: Sprite2D = tank.sprite
	var tk_fw: float = float(tk_s.texture.get_width()) / tk_s.hframes
	var tk_fh: float = float(tk_s.texture.get_height()) / tk_s.vframes
	print("Tank: tex %dx%d, hframes=%d, vframes=%d -> frame size: %.1fx%.1f" % [
		tk_s.texture.get_width(), tk_s.texture.get_height(), tk_s.hframes, tk_s.vframes, tk_fw, tk_fh
	])
	assert(is_equal_approx(tk_fw, 46.0) and is_equal_approx(tk_fh, 46.0), "Tank frame must be 46x46!")
	tank.queue_free()
	
	# Test Bandit
	var bandit_scene = load("res://scenes/ai/bandit.tscn")
	var bandit = bandit_scene.instantiate()
	add_child(bandit)
	var b_s: Sprite2D = bandit.sprite
	var b_fw: float = float(b_s.texture.get_width()) / b_s.hframes
	var b_fh: float = float(b_s.texture.get_height()) / b_s.vframes
	print("Bandit: tex %dx%d, hframes=%d, vframes=%d -> frame size: %.1fx%.1f" % [
		b_s.texture.get_width(), b_s.texture.get_height(), b_s.hframes, b_s.vframes, b_fw, b_fh
	])
	assert(is_equal_approx(b_fw, 32.0) and is_equal_approx(b_fh, 32.0), "Bandit frame must be 32x32!")
	bandit.queue_free()
	
	# Test Animals (Deer, Rabbit, Wolf)
	var animal_scene = load("res://scenes/ai/animal.tscn")
	for atype in [0, 1, 2]: # DEER, RABBIT, WOLF
		var a = animal_scene.instantiate()
		a.animal_type = atype
		add_child(a)
		var a_s: Sprite2D = a.sprite
		var a_fw: float = float(a_s.texture.get_width()) / a_s.hframes
		var a_fh: float = float(a_s.texture.get_height()) / a_s.vframes
		print("Animal %d: tex %dx%d, hframes=%d, vframes=%d -> frame size: %.1fx%.1f" % [
			atype, a_s.texture.get_width(), a_s.texture.get_height(), a_s.hframes, a_s.vframes, a_fw, a_fh
		])
		assert(is_equal_approx(a_fw, a_fh), "Animal frame width must equal height!")
		a.queue_free()
		
	print("\nPASS: ALL ENEMY AND NPC SPRITES HAVE PIXEL-PERFECT FRAME SIZES!")
	get_tree().quit(0)
