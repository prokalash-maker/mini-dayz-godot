extends SceneTree

func _init() -> void:
	print("--- INSPECTING WEAPON TRACKS IN PLAYER.TSCN ---")
	var player_scene = load("res://character/player/player.tscn")
	var player = player_scene.instantiate()
	var anim_player: AnimationPlayer = player.get_node("AnimationPlayer")
	for anim_name in ["idle_rifle_down", "aim_rifle_down", "run_rifle_down", "idle_pistol_down", "aim_pistol_down", "run_pistol_down", "melee_attack_down", "run_melee_down"]:
		if not anim_player.has_animation(anim_name): continue
		var anim = anim_player.get_animation(anim_name)
		for t in range(anim.get_track_count()):
			var p = str(anim.track_get_path(t))
			if "Weapon" in p and ":frame" in p:
				var frames = []
				for k in range(anim.track_get_key_count(t)):
					frames.append(anim.track_get_key_value(t, k))
				print("%-20s -> Track %-30s: %s" % [anim_name, p, str(frames)])
	quit(0)
