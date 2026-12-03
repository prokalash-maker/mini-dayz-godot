extends Node

## PerkManager: Skill Progression & Perks System for Mini DayZ
## Manages survival score, perk points, perk unlocking, and stat multipliers.

signal perk_unlocked(perk_id: String)
signal perk_points_changed(new_points: int)
signal score_changed(new_score: int)

const SCORE_PER_PERK_POINT: int = 100

var score: int = 0
var perk_points: int = 0
var total_points_earned: int = 0

# Dictionary of defined perks: id -> Dictionary of metadata
const PERK_DEFINITIONS := {
	"sprinter": {
		"name": "Sprinter",
		"desc": "Increases running and sprinting speed by 15%.",
		"icon_id": 0
	},
	"camel": {
		"name": "Camel",
		"desc": "Thirst decreases 20% slower in all conditions.",
		"icon_id": 1
	},
	"hamster": {
		"name": "Hamster",
		"desc": "Hunger decreases 20% slower in all conditions.",
		"icon_id": 2
	},
	"frostborn": {
		"name": "Frostborn",
		"desc": "Decreases body heat loss in rain and cold by 25%.",
		"icon_id": 3
	},
	"red_plus": {
		"name": "Red+ (Medic)",
		"desc": "Reduces damage taken from bleeding and illness by 50%.",
		"icon_id": 4
	},
	"sharpshooter": {
		"name": "Sharpshooter",
		"desc": "Increases firearm accuracy by 25% and damage by 20%.",
		"icon_id": 5
	},
	"puncher": {
		"name": "Puncher",
		"desc": "Increases melee and fist damage by 30%.",
		"icon_id": 6
	},
	"blocker": {
		"name": "Blocker",
		"desc": "Grants 20% chance to completely block enemy melee strikes.",
		"icon_id": 7
	},
	"scout": {
		"name": "Scout",
		"desc": "Marks nearby zombies, bandits, and survivors on the minimap.",
		"icon_id": 8
	},
	"trunk_digger": {
		"name": "Trunk Digger",
		"desc": "Grants chance to discover double items in vehicle trunks.",
		"icon_id": 9
	}
}

var unlocked_perks: Dictionary = {}

func _ready() -> void:
	if has_node("/root/SaveManager"):
		SaveManager.register_provider("perks", self)

## Check if player has learned a specific perk
func has_perk(perk_id: String) -> bool:
	return unlocked_perks.get(perk_id, false) == true

## Try unlocking a perk
func unlock_perk(perk_id: String) -> bool:
	if not PERK_DEFINITIONS.has(perk_id):
		return false
	if has_perk(perk_id):
		return false
	if perk_points <= 0:
		return false
	
	perk_points -= 1
	unlocked_perks[perk_id] = true
	perk_unlocked.emit(perk_id)
	perk_points_changed.emit(perk_points)
	
	if has_node("/root/AudioManager"):
		AudioManager.play_ui(AudioManager.SFX_PAD_PAGE)
	
	# Apply immediate changes if needed
	var player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and perk_id == "sprinter":
		if player.has_method("update_speed"):
			player.update_speed()
			
	return true

## Grant an inherent perk without consuming perk points (e.g. character default)
func grant_perk(perk_id: String) -> bool:
	if not PERK_DEFINITIONS.has(perk_id):
		return false
	unlocked_perks[perk_id] = true
	perk_unlocked.emit(perk_id)
	var player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and perk_id == "sprinter":
		if player.has_method("update_speed"):
			player.update_speed()
	return true

## Add survival score and calculate perk points
func add_score(amount: int) -> void:
	if amount <= 0:
		return
	score += amount
	score_changed.emit(score)
	
	# Check for new perk points earned
	var total_deserved: int = score / SCORE_PER_PERK_POINT
	if total_deserved > total_points_earned:
		var diff: int = total_deserved - total_points_earned
		total_points_earned += diff
		perk_points += diff
		perk_points_changed.emit(perk_points)

## Reset all progress on death or new game
func reset() -> void:
	score = 0
	perk_points = 0
	total_points_earned = 0
	unlocked_perks.clear()
	perk_points_changed.emit(0)
	score_changed.emit(0)

# SaveManager provider interface
func serialize() -> Dictionary:
	return {
		"score": score,
		"perk_points": perk_points,
		"total_points_earned": total_points_earned,
		"unlocked_perks": unlocked_perks
	}

func deserialize(data: Dictionary) -> void:
	score = int(data.get("score", 0))
	perk_points = int(data.get("perk_points", 0))
	total_points_earned = int(data.get("total_points_earned", 0))
	unlocked_perks = data.get("unlocked_perks", {})
	perk_points_changed.emit(perk_points)
	score_changed.emit(score)
