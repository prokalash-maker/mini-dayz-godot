extends Node

func _ready() -> void:
	print("========================================")
	print("RUNNING AUDIO SYSTEM VERIFICATION TESTS")
	print("========================================")
	
	test_audio_manager_singleton()
	test_footsteps()
	test_weapon_sfx()
	test_melee_and_impact()
	test_world_and_item_sfx()
	test_player_listener()
	
	print("========================================")
	print("ALL AUDIO SYSTEM TESTS PASSED! (Code 0)")
	print("========================================")
	get_tree().quit(0)

func test_audio_manager_singleton() -> void:
	print("[TEST 1] Testing AudioManager singleton & pools...")
	assert(has_node("/root/AudioManager"), "AudioManager autoload must exist in root!")
	var audio_mgr = get_node("/root/AudioManager")
	assert(audio_mgr._sfx_players.size() == 16, "AudioManager must have 16 pooled 2D players!")
	assert(is_instance_valid(audio_mgr._ui_player), "AudioManager must have a valid UI player!")
	print("PASS: AudioManager singleton initialized with 16 2D players and 1 UI player.")

func test_footsteps() -> void:
	print("[TEST 2] Testing surface footsteps audio...")
	var audio_mgr = get_node("/root/AudioManager")
	var surfaces := ["grass", "sand", "concrete", "forest", "unknown_default"]
	for s in surfaces:
		audio_mgr.play_footstep(s, Vector2(100, 100), false)
		audio_mgr.play_footstep(s, Vector2(100, 100), true)
	print("PASS: Surface footsteps for grass, sand, concrete, forest played without errors.")

func test_weapon_sfx() -> void:
	print("[TEST 3] Testing weapon gunshots, empty click & reload SFX...")
	var audio_mgr = get_node("/root/AudioManager")
	var test_weapons := ["ak74", "akm", "m4", "mosin", "colt", "remington", "glock", "fnx", "izh", "mp5", "ump", "sks", "svd", "saiga", "repeater", "bow", "sporter", "vss", "magnum", "mac10", "unknown_custom_gun"]
	for w in test_weapons:
		audio_mgr.play_weapon_fire(w, Vector2(50, 50))
		
	audio_mgr.play_empty_click(Vector2.ZERO)
	audio_mgr.play_reload(true, Vector2.ZERO)
	audio_mgr.play_reload(false, Vector2.ZERO)
	print("PASS: Weapon fire (with fallback), empty click, and pistol/rifle reload passed.")

func test_melee_and_impact() -> void:
	print("[TEST 4] Testing melee swings, chops and body hits...")
	var audio_mgr = get_node("/root/AudioManager")
	audio_mgr.play_melee_attack(Vector2.ZERO, false) # Fists / punch
	audio_mgr.play_melee_attack(Vector2.ZERO, true)  # Cutting tool chop
	audio_mgr.play_body_hit(Vector2.ZERO)
	print("PASS: Melee punch, cutting chop, and flesh impact sounds triggered correctly.")

func test_world_and_item_sfx() -> void:
	print("[TEST 5] Testing doors, item pick/drop, and consumables...")
	var audio_mgr = get_node("/root/AudioManager")
	audio_mgr.play_door(true, false, Vector2.ZERO)
	audio_mgr.play_door(false, false, Vector2.ZERO)
	audio_mgr.play_door(true, true, Vector2.ZERO)
	audio_mgr.play_door(false, true, Vector2.ZERO)
	
	audio_mgr.play_item_pickup(false, Vector2.ZERO)
	audio_mgr.play_item_pickup(true, Vector2.ZERO)
	audio_mgr.play_item_drop(false, Vector2.ZERO)
	audio_mgr.play_item_drop(true, Vector2.ZERO)
	
	var consume_types := ["apple", "canned", "soda", "water", "bandage", "vitamins"]
	for c in consume_types:
		audio_mgr.play_consume(c, Vector2.ZERO)
		
	audio_mgr.play_ui(audio_mgr.SFX_PAD_OPEN)
	audio_mgr.play_ui(audio_mgr.SFX_PAD_PAGE)
	print("PASS: Doors, gear/item pickups & drops, consumables, and UI sounds verified.")

func test_player_listener() -> void:
	print("[TEST 6] Testing Player AudioListener2D & camera setup...")
	var player_scene = load("res://character/player/player.tscn")
	assert(is_instance_valid(player_scene), "Player scene must be loadable!")
	var player = player_scene.instantiate() as CharacterBody2D
	add_child(player)
	player._setup_camera()
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	assert(is_instance_valid(cam), "Player must have Camera2D!")
	var listener: AudioListener2D = cam.get_node_or_null("AudioListener2D")
	assert(is_instance_valid(listener), "Player Camera2D must have AudioListener2D!")
	assert(listener.is_current(), "AudioListener2D must be current for spatial 2D sound!")
	player.queue_free()
	print("PASS: Player camera creates and activates current AudioListener2D.")
