extends RefCounted

# Holo Siege Item Catalogue
# First playable prototype: 10 real Mascot items.
# Item IDs are permanent; never derive identity from display names.

const UNIT_TAGS := [
	"JP: Gen 0",
	"JP: Gen 1",
	"JP: Gen 2",
	"JP: GAMERS",
	"JP: Gen 3",
	"JP: Gen 4",
	"JP: Gen 5",
	"JP: Gen 6",
	"DEV_IS: RG",
	"DEV_IS: FG",
	"EN: Gen 1",
	"EN: Gen 2",
	"EN: Gen 3",
	"EN: Gen 4",
	"ID: Gen 1",
	"ID: Gen 2",
	"ID: Gen 3"
]

const RARITIES := [
	"Common",
	"Uncommon",
	"Rare",
	"Epic",
	"Legendary"
]

const RARITY_ORDER := {
	"Common": 0,
	"Uncommon": 1,
	"Rare": 2,
	"Epic": 3,
	"Legendary": 4
}


static func get_all_items() -> Array[Dictionary]:
	return [
		{
			"id": "sora_mascot_001",
			"name": "Sora mascot",
			"unit_tag": "JP: Gen 0",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 30,
			"stats": {"cooldown": 3.2, "heal": 10},
			"ability": {
				"effect_type": "adjacent_type_count_shield",
				"trigger": "on_activate",
				"target": "self",
				"positions": ["bottom", "left", "right"],
				"required_item_type": "Mascot",
				"shield_per_matching_item": 2,
				"maximum_shield": 6,
				"duration": "current_battle"
			}
		},
		{
			"id": "roboco_mascot_001",
			"name": "Roboco mascot",
			"unit_tag": "JP: Gen 0",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 20,
			"stats": {"damage": 10, "cooldown": 4.0, "shock": 2},
			"ability": {
				"effect_type": "self_and_enemy_shock_ramp",
				"trigger": "on_activate",
				"enemy_amount_source": "stats.shock",
				"self_initial_shock": 2,
				"both_amounts_increase_each_trigger": 1,
				"duration": "current_battle"
			}
		},
		{
			"id": "suichan_mascot_001",
			"name": "Suichan mascot",
			"unit_tag": "JP: Gen 0",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 25,
			"stats": {"damage": 3, "cooldown": 3.0, "crit": 10},
			"ability": {
				"effect_type": "self_damage_on_crit",
				"trigger": "on_crit",
				"target": "self",
				"damage_bonus": 3,
				"duration": "current_battle",
				"stacking": "additive"
			}
		},
		{
			"id": "miko_mascot_001",
			"name": "Miko mascot",
			"unit_tag": "JP: Gen 0",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 15,
			"stats": {"damage": 5, "cooldown": 3.5, "burn": 3},
			"ability": {
				"effect_type": "chance_self_burn_on_non_crit",
				"trigger": "on_non_crit",
				"target": "self",
				"chance_percent": 5,
				"burn": 1,
				"duration": "current_battle"
			}
		},
		{
			"id": "azki_mascot_001",
			"name": "AZKi mascot",
			"unit_tag": "JP: Gen 0",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 35,
			"stats": {"cooldown": 4.0},
			"ability": {
				"effect_type": "buff_item_above_crit_chance",
				"trigger": "on_activate",
				"target": "immediately_above",
				"crit_chance_bonus": 5,
				"duration": "current_battle",
				"stacking": "additive"
			}
		},
		{
			"id": "hachama_mascot_001",
			"name": "Hachama mascot",
			"unit_tag": "JP: Gen 1",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 20,
			"stats": {"damage": 5, "cooldown": 3.0, "poison": 2},
			"ability": {
				"effect_type": "enemy_poison_ramp_and_chance_self_poison",
				"trigger": "on_activate",
				"enemy_target": "enemy",
				"enemy_poison_source": "stats.poison",
				"enemy_poison_increase_each_trigger": 1,
				"self_target": "self",
				"self_poison_chance_percent": 30,
				"self_poison": 1,
				"duration": "current_battle"
			}
		},
		{
			"id": "oyaku_mascot_001",
			"name": "Oyaku mascot",
			"unit_tag": "JP: Gen 1",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 25,
			"stats": {"cooldown": 4.0, "heal": 6},
			"ability": {
				"effect_type": "left_mascot_self_heal_ramp",
				"trigger": "on_activate",
				"condition_target": "immediately_left",
				"required_item_type": "Mascot",
				"target": "self",
				"heal_bonus_each_trigger": 2,
				"duration": "current_battle",
				"stacking": "additive"
			}
		},
		{
			"id": "korone_mascot_001",
			"name": "Korone mascot",
			"unit_tag": "JP: Gen 1",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 28,
			"stats": {"damage": 8, "cooldown": 3.6, "bleed": 3},
			"ability": {
				"effect_type": "enemy_bleed_ramp_counter_owned_by_self",
				"trigger": "on_activate",
				"target": "enemy",
				"bleed_amount_source": "stats.bleed",
				"bleed_increase_each_trigger": 1,
				"duration": "current_battle"
			}
		},
		{
			"id": "mel_mascot_001",
			"name": "Mel mascot",
			"unit_tag": "JP: Gen 1",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 31,
			"stats": {"damage": 6, "cooldown": 3.2, "lifesteal": 5},
			"ability": {
				"effect_type": "self_lifesteal_ramp",
				"trigger": "on_activate",
				"target": "self",
				"lifesteal_bonus_each_trigger": 5,
				"duration": "current_battle",
				"stacking": "additive"
			}
		},
		{
			"id": "aki_mascot_001",
			"name": "Aki mascot",
			"unit_tag": "JP: Gen 1",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 19,
			"stats": {"damage": 7, "cooldown": 2.8, "poison": 1},
			"ability": {
				"effect_type": "flat_self_poison",
				"trigger": "on_activate",
				"target": "self",
				"poison": 1,
				"duration": "current_battle"
			}
		}
	]


static func get_items_for_tags(selected_unit_tags: Array) -> Array[Dictionary]:
	var eligible: Array[Dictionary] = []
	var selected_lookup := {}

	for unit_tag in selected_unit_tags:
		selected_lookup[str(unit_tag)] = true

	for item in get_all_items():
		if selected_lookup.has(str(item["unit_tag"])):
			eligible.append(item)

	return eligible


static func get_items_by_tag_and_rarity(unit_tag: String, rarity: String) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	if not UNIT_TAGS.has(unit_tag) or not RARITIES.has(rarity):
		return pool

	for item in get_all_items():
		if item["unit_tag"] == unit_tag and item["rarity"] == rarity:
			pool.append(item)

	return pool


static func get_item_by_id(item_id: String) -> Dictionary:
	for item in get_all_items():
		if str(item["id"]) == item_id:
			return item
	return {}


static func validate_catalogue() -> Array[String]:
	var errors: Array[String] = []
	var seen_ids := {}

	for item in get_all_items():
		var item_id := str(item.get("id", ""))
		var unit_tag := str(item.get("unit_tag", ""))
		var rarity := str(item.get("rarity", ""))

		if item_id.is_empty():
			errors.append("Item has an empty ID.")
		elif seen_ids.has(item_id):
			errors.append("Duplicate item ID: " + item_id)
		seen_ids[item_id] = true

		if not UNIT_TAGS.has(unit_tag):
			errors.append("Unknown Unit Tag on item: " + item_id)
		if not RARITIES.has(rarity):
			errors.append("Unknown rarity on item: " + item_id)
		if item.get("item_types", []).is_empty():
			errors.append("Item has no Item Types: " + item_id)
		if not item.has("cost") or int(item["cost"]) < 0:
			errors.append("Item has invalid Cost: " + item_id)
		if not item.has("ability") or not item["ability"] is Dictionary:
			errors.append("Item has invalid ability data: " + item_id)

	return errors
