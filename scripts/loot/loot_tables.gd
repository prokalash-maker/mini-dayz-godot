class_name LootTables
extends RefCounted

## Data-driven weighted loot tables for different location categories and containers.
## Weights determine probability relative to the sum of weights in each category.

enum LootCategory {
	RESIDENTIAL,
	MEDICAL,
	MILITARY,
	INDUSTRIAL,
	HUNTING,
	POLICE,
	CAR_TRUNK,
	SURVIVOR,
	RANDOM_WORLD
}

const TABLES: Dictionary = {
	LootCategory.RESIDENTIAL: [
		{"id": 54, "weight": 14, "min": 1, "max": 1}, # canned beans
		{"id": 55, "weight": 14, "min": 1, "max": 1}, # canned tuna
		{"id": 56, "weight": 10, "min": 1, "max": 1}, # rice
		{"id": 58, "weight": 12, "min": 1, "max": 2}, # apple
		{"id": 51, "weight": 14, "min": 1, "max": 1}, # pipsi
		{"id": 82, "weight": 12, "min": 1, "max": 1}, # water bottle
		{"id": 83, "weight": 6, "min": 1, "max": 1},  # canteen
		{"id": 22, "weight": 15, "min": 1, "max": 3}, # rag
		{"id": 23, "weight": 10, "min": 1, "max": 2}, # bandage
		{"id": 20, "weight": 10, "min": 1, "max": 2}, # matches
		{"id": 107, "weight": 8, "min": 1, "max": 1}, # shirt gray
		{"id": 114, "weight": 8, "min": 1, "max": 1}, # jeans
		{"id": 109, "weight": 6, "min": 1, "max": 1}, # sweater
		{"id": 143, "weight": 6, "min": 1, "max": 1}, # bag
		{"id": 152, "weight": 7, "min": 1, "max": 1}, # baseball bat
		{"id": 163, "weight": 6, "min": 1, "max": 1}, # butcher knife
		# Civilian self-defense firearms & ammunition
		{"id": 197, "weight": 5, "min": 1, "max": 1}, # PM pistol (9x18)
		{"id": 191, "weight": 4, "min": 1, "max": 1}, # Kolt 1911 (.45)
		{"id": 199, "weight": 3, "min": 1, "max": 1}, # Sawed-off Izh-43
		{"id": 185, "weight": 3, "min": 1, "max": 1}, # Sporter 22 rifle
		{"id": 172, "weight": 2, "min": 1, "max": 1}, # Izh-43 shotgun
		{"id": 4, "weight": 8, "min": 5, "max": 15},   # 9mm ammo
		{"id": 5, "weight": 8, "min": 6, "max": 16},   # 9x18 ammo (PM / PB / Bizon)
		{"id": 9, "weight": 6, "min": 5, "max": 12},   # .45 acp ammo
		{"id": 8, "weight": 7, "min": 8, "max": 20},   # .22lr ammo
		{"id": 7, "weight": 6, "min": 2, "max": 6},    # 12cal ammo
	],
	
	LootCategory.MEDICAL: [
		{"id": 23, "weight": 25, "min": 1, "max": 3}, # bandage
		{"id": 24, "weight": 20, "min": 1, "max": 2}, # vitamins
		{"id": 25, "weight": 15, "min": 1, "max": 2}, # tetracycline (antibiotics)
		{"id": 26, "weight": 10, "min": 1, "max": 1}, # morphine
		{"id": 80, "weight": 12, "min": 1, "max": 1}, # saline bag
		{"id": 81, "weight": 8, "min": 1, "max": 1},  # blood bag
		{"id": 84, "weight": 15, "min": 1, "max": 2}, # heat pack
		{"id": 104, "weight": 5, "min": 1, "max": 1}, # paramedic jacket
		{"id": 116, "weight": 5, "min": 1, "max": 1}, # paramedic pants
	],
	
	LootCategory.MILITARY: [
		{"id": 167, "weight": 5, "min": 1, "max": 1}, # ak-74
		{"id": 168, "weight": 4, "min": 1, "max": 1}, # akm
		{"id": 169, "weight": 5, "min": 1, "max": 1}, # aks-74u
		{"id": 176, "weight": 3, "min": 1, "max": 1}, # m4 carbine
		{"id": 187, "weight": 2, "min": 1, "max": 1}, # svd sniper
		{"id": 191, "weight": 8, "min": 1, "max": 1}, # kolt 1911
		{"id": 193, "weight": 8, "min": 1, "max": 1}, # glock
		{"id": 0, "weight": 14, "min": 10, "max": 30}, # 5.45 ammo
		{"id": 1, "weight": 12, "min": 10, "max": 30}, # 5.56 ammo
		{"id": 3, "weight": 12, "min": 10, "max": 30}, # 7.62x39 ammo
		{"id": 2, "weight": 8, "min": 5, "max": 15},   # 7.62 ammo
		{"id": 6, "weight": 8, "min": 10, "max": 20},  # 9x39 ammo (VSS)
		{"id": 28, "weight": 5, "min": 1, "max": 2},  # f1 grenade
		{"id": 78, "weight": 10, "min": 1, "max": 1}, # MRE ration 1
		{"id": 79, "weight": 10, "min": 1, "max": 1}, # MRE ration 2
		{"id": 57, "weight": 8, "min": 1, "max": 1},  # tactical bacon
		{"id": 119, "weight": 6, "min": 1, "max": 1}, # army helmet
		{"id": 138, "weight": 6, "min": 1, "max": 1}, # bulletproof vest
		{"id": 140, "weight": 4, "min": 1, "max": 1}, # kevlar vest
		{"id": 148, "weight": 4, "min": 1, "max": 1}, # mountain backpack
	],
	
	LootCategory.INDUSTRIAL: [
		{"id": 151, "weight": 12, "min": 1, "max": 1}, # hatchet
		{"id": 155, "weight": 8, "min": 1, "max": 1},  # splitting axe
		{"id": 153, "weight": 15, "min": 1, "max": 1}, # crowbar
		{"id": 157, "weight": 12, "min": 1, "max": 1}, # pipe wrench
		{"id": 159, "weight": 10, "min": 1, "max": 1}, # shovel
		{"id": 160, "weight": 6, "min": 1, "max": 1},  # sledgehammer
		{"id": 30, "weight": 20, "min": 1, "max": 2},  # duct tape
		{"id": 31, "weight": 15, "min": 1, "max": 1},  # gasoline
		{"id": 32, "weight": 10, "min": 1, "max": 1},  # car toolbox
		{"id": 17, "weight": 15, "min": 1, "max": 2},  # rope
		{"id": 43, "weight": 8, "min": 1, "max": 2},   # barbed wire
		{"id": 128, "weight": 6, "min": 1, "max": 1},  # hard helmet
		{"id": 118, "weight": 6, "min": 1, "max": 1},  # worker pants
	],
	
	LootCategory.HUNTING: [
		{"id": 155, "weight": 6, "min": 1, "max": 1},  # splitting axe
		{"id": 178, "weight": 8, "min": 1, "max": 1}, # mosin nagant
		{"id": 181, "weight": 10, "min": 1, "max": 1}, # repeater
		{"id": 172, "weight": 12, "min": 1, "max": 1}, # izh-43 shotgun
		{"id": 185, "weight": 12, "min": 1, "max": 1}, # sporter 22
		{"id": 166, "weight": 8, "min": 1, "max": 1},  # crossbow
		{"id": 11, "weight": 10, "min": 3, "max": 8},  # crafted arrow
		{"id": 12, "weight": 8, "min": 3, "max": 6},   # composite arrow
		{"id": 2, "weight": 12, "min": 5, "max": 15},   # 7.62 ammo
		{"id": 10, "weight": 12, "min": 5, "max": 15},  # .357 ammo
		{"id": 7, "weight": 14, "min": 4, "max": 12},   # 12cal shotgun ammo
		{"id": 8, "weight": 15, "min": 10, "max": 30},  # .22lr ammo
		{"id": 164, "weight": 10, "min": 1, "max": 1}, # hunter knife
		{"id": 20, "weight": 15, "min": 1, "max": 2},  # matches
		{"id": 44, "weight": 8, "min": 1, "max": 2},   # bear trap
		{"id": 101, "weight": 8, "min": 1, "max": 1},  # hunter jacket
		{"id": 113, "weight": 8, "min": 1, "max": 1},  # hunter pants
		{"id": 145, "weight": 6, "min": 1, "max": 1},  # hunter backpack
	],
	
	LootCategory.POLICE: [
		{"id": 191, "weight": 12, "min": 1, "max": 1}, # kolt 1911
		{"id": 193, "weight": 15, "min": 1, "max": 1}, # glock
		{"id": 195, "weight": 8, "min": 1, "max": 1},  # magnum
		{"id": 197, "weight": 10, "min": 1, "max": 1}, # pm
		{"id": 179, "weight": 6, "min": 1, "max": 1},  # mp5k
		{"id": 180, "weight": 6, "min": 1, "max": 1},  # remington 870
		{"id": 4, "weight": 20, "min": 10, "max": 30},  # 9mm ammo
		{"id": 5, "weight": 14, "min": 8, "max": 24},   # 9x18 ammo (PM)
		{"id": 9, "weight": 15, "min": 10, "max": 25},  # .45 acp ammo
		{"id": 7, "weight": 12, "min": 6, "max": 12},   # 12cal ammo
		{"id": 133, "weight": 8, "min": 1, "max": 1},  # police hat
		{"id": 138, "weight": 6, "min": 1, "max": 1},  # bulletproof vest
		{"id": 23, "weight": 15, "min": 1, "max": 2},  # bandage
	],
	
	LootCategory.CAR_TRUNK: [
		{"id": 31, "weight": 15, "min": 1, "max": 1}, # gasoline
		{"id": 32, "weight": 12, "min": 1, "max": 1}, # car toolbox
		{"id": 30, "weight": 18, "min": 1, "max": 2}, # duct tape
		{"id": 82, "weight": 15, "min": 1, "max": 1}, # water bottle
		{"id": 54, "weight": 15, "min": 1, "max": 1}, # canned bean
		{"id": 23, "weight": 12, "min": 1, "max": 2}, # bandage
		{"id": 152, "weight": 8, "min": 1, "max": 1}, # baseball bat
		{"id": 191, "weight": 5, "min": 1, "max": 1}, # kolt 1911
		{"id": 4, "weight": 10, "min": 5, "max": 15},  # 9mm ammo
	],
	
	LootCategory.SURVIVOR: [
		{"id": 143, "weight": 10, "min": 1, "max": 1}, # bag
		{"id": 162, "weight": 12, "min": 1, "max": 1}, # army knife
		{"id": 83, "weight": 15, "min": 1, "max": 1},  # canteen
		{"id": 23, "weight": 18, "min": 1, "max": 2},  # bandage
		{"id": 20, "weight": 15, "min": 1, "max": 1},  # matches
		{"id": 27, "weight": 15, "min": 1, "max": 2},  # flare
		{"id": 57, "weight": 10, "min": 1, "max": 1},  # tactical bacon
	],
	
	LootCategory.RANDOM_WORLD: [
		{"id": 64, "weight": 20, "min": 1, "max": 3}, # bilberry
		{"id": 65, "weight": 20, "min": 1, "max": 3}, # cranberry
		{"id": 66, "weight": 20, "min": 1, "max": 3}, # cloudberry
		{"id": 67, "weight": 25, "min": 1, "max": 2}, # mushroom
		{"id": 14, "weight": 15, "min": 1, "max": 4}, # wood sticks
		{"id": 13, "weight": 8, "min": 1, "max": 1},  # ashwood stick
		{"id": 22, "weight": 10, "min": 1, "max": 2}, # rag
	]
}

## Select a random item entry from the given category using weight probability
static func roll_item(category: LootCategory, rng: RandomNumberGenerator = null) -> Dictionary:
	if not TABLES.has(category):
		return {}
	var list: Array = TABLES[category]
	if list.is_empty():
		return {}
		
	var total_weight := 0
	for entry in list:
		total_weight += entry.get("weight", 1)
		
	var roll: int
	if rng:
		roll = rng.randi_range(1, total_weight)
	else:
		roll = randi_range(1, total_weight)
		
	var running_sum := 0
	for entry in list:
		running_sum += entry.get("weight", 1)
		if roll <= running_sum:
			var count: int = entry.get("min", 1)
			var max_c: int = entry.get("max", 1)
			if max_c > count:
				count = rng.randi_range(count, max_c) if rng else randi_range(count, max_c)
			return {
				"id": entry["id"],
				"count": count
			}
	return list[0]
