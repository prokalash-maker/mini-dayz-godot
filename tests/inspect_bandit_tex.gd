extends SceneTree

func _init() -> void:
	print("--- INSPECTING BANDIT & WEAPON TEXTURES ---")
	var tex_bandit = load("res://asset/images/character/bandit_skin.png") as Texture2D
	if tex_bandit:
		print("bandit_skin.png: width=%d, height=%d" % [tex_bandit.get_width(), tex_bandit.get_height()])
		
	var tex_player_bandit = load("res://asset/images/character/player_skin_bandit.png") as Texture2D
	if tex_player_bandit:
		print("player_skin_bandit.png: width=%d, height=%d" % [tex_player_bandit.get_width(), tex_player_bandit.get_height()])
		
	var tex_kolt = load("res://asset/images/equipment/weapon/pistol/colt.png")
	if not tex_kolt:
		# Search where pistol images are
		print("colt.png not found directly")
	
	var weapons := [
		"res://asset/images/equipment/weapon/main/ak-74.png",
		"res://asset/images/equipment/weapon/main/mosin.png",
		"res://asset/images/equipment/weapon/main/repeater.png",
		"res://asset/images/equipment/weapon/pistol/sawed_izh-43.png",
		"res://asset/images/equipment/weapon/melee/hatchet.png"
	]
	for w in weapons:
		if ResourceLoader.exists(w):
			var t = load(w) as Texture2D
			print("Weapon %s: width=%d, height=%d" % [w.get_file(), t.get_width(), t.get_height()])
			
	quit(0)
