extends SceneTree

func _init() -> void:
	print("--- INSPECTING ANIMATION FRAMES IN PLAYER.TSCN ---")
	var player_scene = load("res://character/player/player.tscn")
	var player = player_scene.instantiate()
	var anim_player: AnimationPlayer = player.get_node("AnimationPlayer")
	for anim_name in anim_player.get_animation_list():
		var anim = anim_player.get_animation(anim_name)
		var track_idx = -1
		for t in range(anim.get_track_count()):
			if anim.track_get_path(t) == NodePath("Sprites/Skin:frame"):
				track_idx = t
				break
		var frames = []
		if track_idx >= 0:
			for k in range(anim.track_get_key_count(track_idx)):
				frames.append(anim.track_get_key_value(track_idx, k))
		print("Anim %-20s -> Frames: %s" % [anim_name, str(frames)])
	quit(0)
