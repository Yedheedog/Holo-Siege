extends RefCounted

# Holo Siege Item Catalogue
# Expanded playable catalogue: original 10 Mascots plus supplied JP Gen2–Gen4 and GAMERS items.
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
		},
		{
			"id": "onion_maid_anchor_aqua_001",
			"name": "Onion Maid Anchor (Aqua)",
			"unit_tag": "JP: Gen 2",
			"rarity": "Common",
			"item_types": ["Gear"],
			"cost": 26,
			"stats": {"damage": 6, "cooldown": 3.2, "block": 4},
			"ability": {"effect_type": "on_trigger_gain_block", "trigger": "on_activate", "block_bonus": 2}
		},
		{
			"id": "garlic_spellbook_shion_001",
			"name": "Garlic Spellbook (Shion)",
			"unit_tag": "JP: Gen 2",
			"rarity": "Common",
			"item_types": ["Magic"],
			"cost": 24,
			"stats": {"damage": 4, "cooldown": 3.5, "charges": 2, "poison": 2},
			"ability": {"effect_type": "left_magic_enemy_poison", "trigger": "on_activate", "conditions": [{"position": "left", "item_type": "Magic"}], "logic": "AND", "enemy_poison": 3}
		},
		{
			"id": "oni_twin_blades_ayame_001",
			"name": "Oni Twin Blades (Ayame)",
			"unit_tag": "JP: Gen 2",
			"rarity": "Common",
			"item_types": ["Weapon"],
			"cost": 30,
			"stats": {"damage": 5, "cooldown": 2.8, "crit": 10, "burn": 2},
			"ability": {"effect_type": "bleed_on_crit", "trigger": "on_crit", "bleed": 3}
		},
		{
			"id": "nurses_choco_syrup_choco_001",
			"name": "Nurse's Choco Syrup (Choco)",
			"unit_tag": "JP: Gen 2",
			"rarity": "Common",
			"item_types": ["Food"],
			"cost": 22,
			"stats": {"cooldown": 3.6, "multicast": 1, "heal": 6},
			"ability": {"effect_type": "heal_per_enemy_poison", "trigger": "on_activate", "heal_per_stack": 2, "maximum_heal": 6}
		},
		{
			"id": "subatomo_duck_whistle_subaru_001",
			"name": "Subatomo Duck Whistle (Subaru)",
			"unit_tag": "JP: Gen 2",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 25,
			"stats": {"damage": 5, "cooldown": 3.0, "charges": 2, "shock": 2},
			"ability": {"effect_type": "restore_right_charge", "trigger": "on_activate", "target_position": "immediately_right", "charge_restore": 1}
		},
		{
			"id": "fubuzila_fubuki_001",
			"name": "Fubuzila (Fubuki)",
			"unit_tag": "JP: GAMERS",
			"rarity": "Common",
			"item_types": ["Mascot"],
			"cost": 24,
			"stats": {"cooldown": 3.0, "burn": 10},
			"ability": {}
		},
		{
			"id": "miofa_tarot_mio_001",
			"name": "Miofa Tarot (Mio)",
			"unit_tag": "JP: GAMERS",
			"rarity": "Common",
			"item_types": ["Magic"],
			"cost": 26,
			"stats": {"cooldown": 3.5, "block": 3, "heal": 2},
			"ability": {"effect_type": "heal_if_side_magic", "trigger": "on_activate", "positions": ["left", "right"], "item_type": "Magic", "heal": 2}
		},
		{
			"id": "nousagi_carrot_launcher_pekora_001",
			"name": "Nousagi Carrot Launcher (Pekora)",
			"unit_tag": "JP: Gen 3",
			"rarity": "Common",
			"item_types": ["Weapon"],
			"cost": 28,
			"stats": {"damage": 8, "cooldown": 3.2, "crit": 10},
			"ability": {"effect_type": "bottom_mascot_multicast", "trigger": "on_activate", "position": "bottom", "item_type": "Mascot", "multicast_bonus": 1, "duration": "current_battle"}
		},
		{
			"id": "elven_flare_bow_flare_001",
			"name": "Elven Flare Bow (Flare)",
			"unit_tag": "JP: Gen 3",
			"rarity": "Common",
			"item_types": ["Weapon"],
			"cost": 26,
			"stats": {"damage": 11, "cooldown": 2.0, "multicast": 1},
			"ability": {}
		},
		{
			"id": "mace_of_gyudon_noel_001",
			"name": "Mace of Gyudon (Noel)",
			"unit_tag": "JP: Gen 3",
			"rarity": "Common",
			"item_types": ["Weapon"],
			"cost": 27,
			"stats": {"damage": 7, "cooldown": 3.5},
			"ability": {"effect_type": "on_trigger_gain_block", "trigger": "on_activate", "block_bonus": 1}
		},
		{
			"id": "ahoy_pirate_compass_marine_001",
			"name": "Ahoy! Pirate Compass (Marine)",
			"unit_tag": "JP: Gen 3",
			"rarity": "Common",
			"item_types": ["Gear"],
			"cost": 35,
			"stats": {"cooldown": 3.4, "charges": 3},
			"ability": {"effect_type": "gain_gold", "trigger": "on_activate", "gold": 3}
		},
		{
			"id": "necrobook_rushia_001",
			"name": "Necrobook (Rushia)",
			"unit_tag": "JP: Gen 3",
			"rarity": "Common",
			"item_types": ["Magic"],
			"cost": 28,
			"stats": {"cooldown": 3.2, "multicast": 2, "heal": 4},
			"ability": {"effect_type": "heal_if_side_magic", "trigger": "on_activate", "positions": ["left", "right"], "item_type": "Magic", "heal": 2}
		},
		{
			"id": "watames_acoustic_guitar_watame_001",
			"name": "Watame's Acoustic Guitar (Watame)",
			"unit_tag": "JP: Gen 4",
			"rarity": "Common",
			"item_types": ["Weapon"],
			"cost": 28,
			"stats": {"cooldown": 3.0, "heal": 4},
			"ability": {"effect_type": "shield_if_side_weapon", "trigger": "on_activate", "positions": ["left", "right"], "item_type": "Weapon", "block": 1}
		},
		{
			"id": "towas_bibi_crown_towa_001",
			"name": "Towa's Bibi Crown (Towa)",
			"unit_tag": "JP: Gen 4",
			"rarity": "Common",
			"item_types": ["Gear"],
			"cost": 29,
			"stats": {"damage": 6, "cooldown": 3.2, "burn": 2},
			"ability": {"effect_type": "burn_per_adjacent_tag", "trigger": "on_activate", "positions": ["left", "right"], "unit_tag": "JP: Gen 4", "burn_per_matching_item": 1}
		},
		{
			"id": "lunas_candy_wand_luna_001",
			"name": "Luna's Candy Wand (Luna)",
			"unit_tag": "JP: Gen 4",
			"rarity": "Common",
			"item_types": ["Magic"],
			"cost": 27,
			"stats": {"cooldown": 3.4, "heal": 5},
			"ability": {"effect_type": "reduce_own_remaining_cooldown", "trigger": "on_activate", "cooldown_reduction": 0.3}
		},
		{
			"id": "kanatas_gorilla_grip_kanata_001",
			"name": "Kanata's Gorilla Grip (Kanata)",
			"unit_tag": "JP: Gen 4",
			"rarity": "Common",
			"item_types": ["Weapon"],
			"cost": 30,
			"stats": {"cooldown": 8.0, "crit": 15},
			"ability": {"effect_type": "buff_left_item_damage", "trigger": "on_activate", "position": "left", "damage_bonus": 10, "duration": "current_battle"}
		},
		{
			"id": "asacoco_injections_consumable_001",
			"name": "Asacoco Injections (Coco)",
			"unit_tag": "JP: Gen 4",
			"rarity": "Common",
			"item_types": ["Consumable"],
			"cost": 32,
			"is_consumable": true,
			"ability": {"effect_type": "consumable_add_stats", "burn": 3, "bleed": 3, "duration": "run"}
		},
		{
			"id": "ebifrion_consumable_001",
			"name": "Ebifrion",
			"unit_tag": "JP: Gen 1",
			"rarity": "Common",
			"item_types": ["Consumable"],
			"cost": 24,
			"is_consumable": true,
			"ability": {"effect_type": "consumable_add_stats", "heal": 6, "duration": "run"}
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
