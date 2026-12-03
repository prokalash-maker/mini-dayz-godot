extends BaseAI

class_name SurvivorAI

## SurvivorAI: Neutral human survivors inhabiting the island.
## Friendly towards the player, hostile towards zombies & bandits.
## Offers survival requests/quests, rewards the player with valuable gear,
## and awards Survival XP to PerkManager.

enum QuestType {
	NEED_BANDAGE,
	NEED_FOOD,
	NEED_AMMO
}

@export var quest_type: QuestType = QuestType.NEED_BANDAGE
@export var is_friendly: bool = true

var quest_completed: bool = false
var trade_offers: Array = []
var survivor_skin_tex: Texture2D = null
var sprite: Sprite2D
var weapon_sprite: Sprite2D
var audio_player: AudioStreamPlayer2D

var anim_timer: float = 0.0
var anim_fps: float = 7.0
var current_dir_idx: int = 0
var shoot_cooldown: float = 0.0

const SKINS := [
	"res://asset/images/character/player_skin/player_skin_survivalist.png",
	"res://asset/images/character/player_skin/player_skin_veteran.png",
	"res://asset/images/character/player_skin/player_skin_doc.png",
	"res://asset/images/character/player_skin/player_skin_def_1.png"
]

func _ready() -> void:
	entity_name = "Survivor"
	faction = "survivor"
	max_health = 80.0
	walk_speed = 22.0
	run_speed = 55.0
	vision_range = 260.0
	hearing_range = 700.0
	attack_range = 200.0
	
	quest_type = QuestType.values().pick_random()
	_generate_trade_offers()
	
	_setup_nodes()
	super._ready()
	add_to_group("survivors")

func _setup_nodes() -> void:
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col:
		col = CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 8.0
		col.shape = circle
		add_child(col)
		
	sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		add_child(sprite)
		
	var skin_path: String = SKINS.pick_random()
	if ResourceLoader.exists(skin_path):
		survivor_skin_tex = load(skin_path) as Texture2D
		sprite.texture = survivor_skin_tex
		sprite.hframes = 4
		sprite.vframes = maxi(1, int(survivor_skin_tex.get_height() / 32))
		sprite.frame = 0
		sprite.position = Vector2(0, -14)

	weapon_sprite = get_node_or_null("WeaponSprite") as Sprite2D
	if not weapon_sprite:
		weapon_sprite = Sprite2D.new()
		weapon_sprite.name = "WeaponSprite"
		add_child(weapon_sprite)
		
	# Equip a visible rifle/mosin
	var mosin_res = MainWeapon.RES_TABLE.get(178) # Mosin
	if mosin_res and mosin_res.texture:
		weapon_sprite.texture = mosin_res.texture
		weapon_sprite.position = Vector2(0, -14)
		weapon_sprite.hframes = 4
		weapon_sprite.vframes = 16
		weapon_sprite.frame = 0

	audio_player = get_node_or_null("AudioStreamPlayer2D") as AudioStreamPlayer2D
	if not audio_player:
		audio_player = AudioStreamPlayer2D.new()
		audio_player.max_distance = 600.0
		add_child(audio_player)

func _physics_process(delta: float) -> void:
	if current_state == AIState.DEAD:
		return
		
	shoot_cooldown = maxf(0.0, shoot_cooldown - delta)
	super._physics_process(delta)
	
	_animate_sprite(delta)

## Scan for hostile entities (zombies and bandits)
func _scan_perception() -> void:
	if current_state == AIState.DEAD:
		return
	if is_instance_valid(current_target) and not current_target.is_queued_for_deletion():
		if current_target.get("current_state") == AIState.DEAD or current_target.get("is_dead") == true:
			current_target = null
		elif global_position.distance_to(current_target.global_position) > vision_range * 1.5:
			current_target = null
			set_state(AIState.SEARCH)
			return
		else:
			target_last_known_pos = current_target.global_position
			return

	# Survivors only target hostiles (zombies and bandits)
	var threats: Array[Node] = []
	threats.append_array(get_tree().get_nodes_in_group("zombie"))
	threats.append_array(get_tree().get_nodes_in_group("bandit"))
	
	# If player attacked us, player is also a threat
	if not is_friendly:
		var players := get_tree().get_nodes_in_group("player")
		threats.append_array(players)
		
	var closest_dist := vision_range
	var closest_target: Node2D = null
	
	for threat in threats:
		if is_instance_valid(threat) and threat is Node2D:
			if "current_state" in threat and threat.current_state == AIState.DEAD:
				continue
			var d := global_position.distance_to(threat.global_position)
			if d < closest_dist and _has_line_of_sight(threat.global_position, threat as Node2D):
				closest_dist = d
				closest_target = threat as Node2D
				
	if closest_target:
		current_target = closest_target
		target_last_known_pos = closest_target.global_position
		set_state(AIState.CHASE)

## Shoot at threats
func _perform_attack(target: Node2D) -> void:
	if shoot_cooldown > 0.0 or not is_instance_valid(target):
		return
	shoot_cooldown = 2.0
	var dir := (target.global_position - global_position).normalized()
	facing_direction = dir
	
	if has_node("/root/AudioManager"):
		AudioManager.play_weapon_fire("mosin", global_position)
	EventBus.noise_emitted.emit(global_position, 800.0, "gunshot")
	
	var damage := randf_range(28.0, 42.0)
	if target.has_method("take_damage"):
		target.take_damage(damage, self)
	elif "health" in target:
		target.health -= damage
	if not (target is BaseAI):
		EventBus.entity_damaged.emit(target, damage, self)

## Player interaction and quest dialog
func interact(player: CharacterBody2D) -> String:
	if not is_friendly:
		return "Get away from me!"
		
	if quest_completed:
		_open_trade_modal(player)
		return "Good to see you again! Take a look at what I've got for trade."
		
	var inv: PlayerInventory = player.inventory if "inventory" in player else null
	if not is_instance_valid(inv):
		_open_trade_modal(player)
		return "Hello there survivor. Care to trade?"
		
	var has_item: bool = false
	var required_item_id: int = -1
	var quest_name: String = ""
	
	match quest_type:
		QuestType.NEED_BANDAGE:
			quest_name = "Bandage"
			# Check for bandage (23) or rag (22)
			for gear in inv.equipment_slots:
				if is_instance_valid(gear) and gear is Gear:
					for sub in gear.slots:
						if is_instance_valid(sub) and (sub.get_item_id() == 23 or sub.get_item_id() == 22):
							has_item = true
							required_item_id = sub.get_item_id()
							break
					if has_item: break
		QuestType.NEED_FOOD:
			quest_name = "Food"
			# Check for canned beans (54) or apple (58) or cooked meat (71)
			for gear in inv.equipment_slots:
				if is_instance_valid(gear) and gear is Gear:
					for sub in gear.slots:
						if is_instance_valid(sub) and (sub.get_item_id() == 54 or sub.get_item_id() == 58 or sub.get_item_id() == 71):
							has_item = true
							required_item_id = sub.get_item_id()
							break
					if has_item: break
		QuestType.NEED_AMMO:
			quest_name = "Ammo"
			# Check for any ammo in inventory
			for gear in inv.equipment_slots:
				if is_instance_valid(gear) and gear is Gear:
					for sub in gear.slots:
						if is_instance_valid(sub) and sub.get_item_id() in range(0, 11):
							has_item = true
							required_item_id = sub.get_item_id()
							break
					if has_item: break
					
	if has_item:
		# Consume the requested item from player (exactly 1 unit)
		var consumed: bool = false
		for gear in inv.equipment_slots:
			if consumed:
				break
			if is_instance_valid(gear) and gear is Gear:
				for i in range(gear.slots.size()):
					var sub = gear.slots[i]
					if is_instance_valid(sub) and sub.get_item_id() == required_item_id:
						if sub is NumberItem and sub.number > 1:
							sub.number -= 1
						else:
							gear.slots[i] = null
							sub.queue_free()
						consumed = true
						break
						
		# Give player reward!
		var rewards := [36, 3, 20, 16] # ACOG scope (36), 7.62 ammo (3), Matches (20), Campfire kit (16)
		var reward_id: int = rewards.pick_random()
		var reward_item := ItemCreator.create_item_from_id(reward_id)
		if reward_item is NumberItem:
			reward_item.number = 15 if reward_id == 3 else 1
			
		if not inv.put_to_inventory(reward_item, false):
			reward_item.global_position = global_position + Vector2(randf_range(-16, 16), 16)
			get_parent().add_child.call_deferred(reward_item)
			
		inv.update_inventory_ui()
		quest_completed = true
		
		# Award Survival Score to PerkManager!
		if has_node("/root/PerkManager"):
			PerkManager.add_score(100)
			
		if has_node("/root/AudioManager"):
			AudioManager.play_ui(AudioManager.SFX_PAD_PAGE)
			
		_open_trade_modal(player)
		return "God bless you! Take this in return (+100 Score). Let's trade more!"
	else:
		_open_trade_modal(player)
		return "I'm dangerously low on %s. But we can barter if you need supplies!" % quest_name

func _generate_trade_offers() -> void:
	var potential_trades := [
		{"give_id": 4, "give_name": "9mm Ammo", "give_count": 10, "receive_id": 91, "receive_name": "Cleaning Kit", "receive_count": 1, "trades_left": 2},
		{"give_id": 9, "give_name": ".45 ACP Ammo", "give_count": 14, "receive_id": 40, "receive_name": "Red Dot Sight", "receive_count": 1, "trades_left": 1},
		{"give_id": 54, "give_name": "Canned Beans", "give_count": 2, "receive_id": 36, "receive_name": "ACOG Scope", "receive_count": 1, "trades_left": 1},
		{"give_id": 71, "give_name": "Cooked Meat", "give_count": 1, "receive_id": 3, "receive_name": "7.62x39 Ammo", "receive_count": 20, "trades_left": 3},
		{"give_id": 58, "give_name": "Red Apple", "give_count": 3, "receive_id": 86, "receive_name": "Tomato Seeds", "receive_count": 1, "trades_left": 2},
		{"give_id": 23, "give_name": "Bandage", "give_count": 2, "receive_id": 81, "receive_name": "Blood Bag", "receive_count": 1, "trades_left": 2},
		{"give_id": 7, "give_name": "12-Gauge Shells", "give_count": 10, "receive_id": 39, "receive_name": "PU Scope", "receive_count": 1, "trades_left": 1},
		{"give_id": 83, "give_name": "Canteen", "give_count": 1, "receive_id": 41, "receive_name": "Silencer", "receive_count": 1, "trades_left": 1},
		{"give_id": 87, "give_name": "Pepper Seeds", "give_count": 1, "receive_id": 0, "receive_name": "5.45x39 Ammo", "receive_count": 20, "trades_left": 2}
	]
	potential_trades.shuffle()
	trade_offers = [potential_trades[0], potential_trades[1], potential_trades[2]]

func _open_trade_modal(player: CharacterBody2D) -> void:
	var trade_ui := get_tree().root.find_children("*", "TradeModal", true, false)
	var modal: Node = null
	if not trade_ui.is_empty():
		modal = trade_ui.front()
	else:
		var scene := load("res://scenes/ui/trade_modal.tscn") as PackedScene
		if scene:
			modal = scene.instantiate()
			get_tree().root.add_child(modal)
	if modal and modal.has_method("open_trade"):
		modal.open_trade(self, player)

func take_damage(amount: float, attacker: Node = null) -> void:
	if is_instance_valid(attacker) and attacker.is_in_group("player"):
		is_friendly = false
		current_target = attacker as Node2D
		set_state(AIState.CHASE)
	super.take_damage(amount, attacker)

func _animate_sprite(delta: float) -> void:
	if not sprite:
		return
	var is_moving := velocity.length() > 5.0
	var dir_idx := 0
	if abs(facing_direction.x) > abs(facing_direction.y):
		dir_idx = 2 if facing_direction.x > 0 else 3 # Right (2), Left (3)
	else:
		dir_idx = 0 if facing_direction.y > 0 else 1 # Down (0), Up (1)
		
	current_dir_idx = dir_idx
	if is_moving:
		anim_timer += delta * anim_fps
		var frame := int(anim_timer) % 4
		sprite.frame = ((dir_idx + 1) * 4) + frame
		if weapon_sprite:
			weapon_sprite.frame = ((dir_idx + 1) * 4) + frame
	else:
		anim_timer = 0.0
		sprite.frame = dir_idx
		if weapon_sprite:
			weapon_sprite.frame = dir_idx

func _on_death() -> void:
	remove_from_group("survivors")
	if weapon_sprite:
		weapon_sprite.visible = false
	if sprite:
		sprite.rotation = PI * 0.5
		sprite.modulate = Color(0.6, 0.6, 0.6, 0.8)
	# Drop weapon or supplies on ground
	var loot_options: Array[int] = [178, 20, 23, 71]
	var loot_id: int = loot_options.pick_random()
	var drop := ItemCreator.create_item_from_id(loot_id)
	if is_instance_valid(drop):
		drop.global_position = global_position
		get_parent().add_child.call_deferred(drop)
