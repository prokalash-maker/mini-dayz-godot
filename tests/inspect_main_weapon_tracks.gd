extends SceneTree

func _init() -> void:
	print("--- INSPECTING MAIN WEAPON TRACKS IN PLAYER.TSCN ---")
	var player_scene = load("res://character/player/player.tscn")
	var player = player_scene.instantiate()
	var anim_player: AnimationPlayer = player.get_node("AnimationPlayer")
	for anim_name in anim_player.get_animation_list():
		var anim = anim_player.get_animation(anim_name)
		for t in range(anim.get_track_count()):
			var p = str(anim.track_get_path(t))
			if "MainWeapon:frame" in p:
				var frames = []
				for k in range(anim.track_get_key_count(t)):
					frames.append(anim.track_get_key_value(t, k))
				print("%-20s -> MainWeapon:frame: %s" % [anim_name, str(frames)])
	quit(0)
