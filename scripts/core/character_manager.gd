extends Node

## CharacterManager: Handles playable survivor definitions, unlocks, inherent perks, and initial loadouts.
## Features canonical Mini DayZ characters (Garry, Tom, John, Doc, Billy, Aika, Gorka).

signal character_selected(char_id: String)

const CHARACTERS: Dictionary = {
	"garry": {
		"id": "garry",
		"name": "Garry",
		"title": "Civilian Survivor",
		"skin": "res://asset/images/character/player_skin/player_skin_def_1.png",
		"desc": "An adaptable civilian who managed to survive the initial outbreak. Hunger decreases 20% slower.",
		"perk": "hamster",
		"perk_name": "Hamster (Hunger -20%)",
		"items": [
			{"id": 162, "name": "Army Knife", "count": 1},
			{"id": 22, "name": "Clean Rags", "count": 2},
			{"id": 58, "name": "Red Apples", "count": 2}
		],
		"unlocked_by_default": true,
		"unlock_desc": "Unlocked by default"
	},
	"tom": {
		"id": "tom",
		"name": "Tom",
		"title": "Lumberjack",
		"skin": "res://asset/images/character/player_skin/player_skin_redneck.png",
		"desc": "Burly woodsman armed with a durable hatchet. Hits 30% harder in close-quarters melee combat.",
		"perk": "puncher",
		"perk_name": "Puncher (Melee Damage +30%)",
		"items": [
			{"id": 151, "name": "Hatchet", "count": 1},
			{"id": 54, "name": "Canned Beans", "count": 1},
			{"id": 20, "name": "Matches", "count": 1}
		],
		"unlocked_by_default": true,
		"unlock_desc": "Unlocked by default"
	},
	"john": {
		"id": "john",
		"name": "John",
		"title": "Hunter",
		"skin": "res://asset/images/character/player_skin/player_skin_survivalist.png",
		"desc": "Seasoned tracker attuned to cold climates. Body heat drops 25% slower in rain and snow.",
		"perk": "frostborn",
		"perk_name": "Frostborn (Cold Loss -25%)",
		"items": [
			{"id": 181, "name": "Repeater Rifle", "count": 1},
			{"id": 9, "name": ".45 ACP Ammo", "count": 14},
			{"id": 23, "name": "Bandage", "count": 1},
			{"id": 83, "name": "Canteen", "count": 1}
		],
		"unlocked_by_default": true,
		"unlock_desc": "Unlocked by default"
	},
	"peter": {
		"id": "peter",
		"name": "Doc",
		"title": "Field Medic",
		"skin": "res://asset/images/character/player_skin/player_skin_doc.png",
		"desc": "Trauma doctor with emergency field medicine expertise. Takes 50% less bleeding and sickness damage.",
		"perk": "red_plus",
		"perk_name": "Red+ (Bleed/Sick Dmg -50%)",
		"items": [
			{"id": 23, "name": "Bandages", "count": 2},
			{"id": 81, "name": "Blood Bag", "count": 1},
			{"id": 162, "name": "Army Knife", "count": 1}
		],
		"unlocked_by_default": true,
		"unlock_desc": "Unlocked by default"
	},
	"billy": {
		"id": "billy",
		"name": "Billy",
		"title": "Biker",
		"skin": "res://asset/images/character/player_skin/player_skin_biker.png",
		"desc": "Adrenaline-fueled survivor with unmatched stamina. Runs and sprints 15% faster.",
		"perk": "sprinter",
		"perk_name": "Sprinter (Movement Speed +15%)",
		"items": [
			{"id": 191, "name": "Kolt 1911 Pistol", "count": 1},
			{"id": 9, "name": ".45 ACP Ammo", "count": 14},
			{"id": 22, "name": "Clean Rag", "count": 1},
			{"id": 52, "name": "Spite Soda", "count": 1}
		],
		"unlocked_by_default": true,
		"unlock_desc": "Unlocked by default"
	},
	"aika": {
		"id": "aika",
		"name": "Aika",
		"title": "Survivalist",
		"skin": "res://asset/images/character/player_skin/player_skin_aika.png",
		"desc": "Stealth scout armed with a silent hunting crossbow. Thirst decreases 20% slower.",
		"perk": "camel",
		"perk_name": "Camel (Thirst -20%)",
		"items": [
			{"id": 166, "name": "Hunting Crossbow", "count": 1},
			{"id": 11, "name": "Crafted Arrows", "count": 10},
			{"id": 23, "name": "Bandage", "count": 1},
			{"id": 83, "name": "Canteen", "count": 1}
		],
		"unlocked_by_default": true,
		"unlock_desc": "Unlocked by default"
	},
	"veteran": {
		"id": "veteran",
		"name": "Gorka",
		"title": "Special Forces",
		"skin": "res://asset/images/character/player_skin/player_skin_veteran.png",
		"desc": "Elite military operative. Pinpoint weapon precision (+25% accuracy, +20% firearm damage).",
		"perk": "sharpshooter",
		"perk_name": "Sharpshooter (Accuracy +25%, Dmg +20%)",
		"items": [
			{"id": 178, "name": "Mosin-Nagant Sniper", "count": 1},
			{"id": 2, "name": "7.62 Ammo", "count": 15},
			{"id": 140, "name": "Kevlar Vest", "count": 1},
			{"id": 23, "name": "Bandage", "count": 1}
		],
		"unlocked_by_default": false,
		"unlock_score": 1000,
		"unlock_desc": "Unlock: Score 1,000+ points or Evacuate Island"
	}
}

const UNLOCKS_PATH := "user://unlocked_characters.cfg"
var _unlocked_cache: Dictionary = {}
var _unlocks_loaded: bool = false

func _ensure_unlocks_loaded() -> void:
	if _unlocks_loaded:
		return
	_unlocks_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(UNLOCKS_PATH) == OK:
		for k in cfg.get_section_keys("unlocked"):
			_unlocked_cache[k] = bool(cfg.get_value("unlocked", k, false))

func unlock_character(char_id: String) -> void:
	_ensure_unlocks_loaded()
	if _unlocked_cache.get(char_id, false):
		return
	_unlocked_cache[char_id] = true
	var cfg := ConfigFile.new()
	cfg.load(UNLOCKS_PATH)
	cfg.set_value("unlocked", char_id, true)
	cfg.save(UNLOCKS_PATH)

func get_character_keys() -> Array[String]:
	return ["garry", "tom", "john", "peter", "billy", "aika", "veteran"]

func get_character(char_id: String) -> Dictionary:
	return CHARACTERS.get(char_id, CHARACTERS["garry"])

func is_character_unlocked(char_id: String) -> bool:
	_ensure_unlocks_loaded()
	var char_data: Dictionary = get_character(char_id)
	if char_data.get("unlocked_by_default", false):
		return true
	if _unlocked_cache.get(char_id, false):
		return true
	if SaveManager.has_character_profile():
		unlock_character(char_id)
		return true
	if has_node("/root/PerkManager") and PerkManager.score >= int(char_data.get("unlock_score", 1000)):
		unlock_character(char_id)
		return true
	return false

func apply_skin_only(player: CharacterBody2D, char_id: String) -> void:
	if not is_instance_valid(player):
		return
	var char_data: Dictionary = get_character(char_id)
	var skin_path: String = str(char_data.get("skin", ""))
	if skin_path != "" and player.has_method("set_skin"):
		player.set_skin(skin_path)

func apply_character_to_player(player: CharacterBody2D, char_id: String) -> void:
	if not is_instance_valid(player):
		return
	var char_data: Dictionary = get_character(char_id)
	
	# 1. Apply visual skin
	var skin_path: String = char_data.get("skin", "")
	if player.has_method("set_skin"):
		player.set_skin(skin_path)
		
	# 2. Grant inherent perk
	var perk_id: String = char_data.get("perk", "")
	if perk_id != "" and has_node("/root/PerkManager"):
		PerkManager.grant_perk(perk_id)
		
	# 3. Give starting loadout
	if "inventory" in player and is_instance_valid(player.inventory):
		var inv = player.inventory
		var items_list: Array = char_data.get("items", [])
		for it_spec in items_list:
			var it_id: int = it_spec.get("id", -1)
			var count: int = it_spec.get("count", 1)
			if it_id >= 0:
				var item = ItemCreator.create_item_from_id(it_id)
				if item:
					if item is NumberItem:
						item.number = count
					inv.put_to_inventory(item, false)
		inv.update_inventory_ui()
		
	EventBus.status_message_announced.emit("Playing as %s (%s) - %s" % [char_data.name, char_data.title, char_data.perk_name])
