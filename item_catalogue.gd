extends RefCounted

# Holo Siege Item Catalogue
# Every Unit Tag owns an independent pool with all five rarity tiers.
# Entries are placeholders until community feedback and item design are finalized.
# Add more entries to a tag/rarity pool by following the same dictionary schema.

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

# Returns all 85 starter placeholders: one item in each tag/rarity category.
# Each item belongs to exactly one Unit Tag and exactly one rarity.
static func get_all_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []

	for unit_tag in UNIT_TAGS:
		for rarity in RARITIES:
			var tag_id := _make_id(str(unit_tag))
			var rarity_id := str(rarity).to_lower()
			var item_id := tag_id + "_" + rarity_id + "_001"
			var display_tag := str(unit_tag).replace(": ", " ")

			items.append({
				"id": item_id,
				"name": display_tag + " " + str(rarity) + " Placeholder",
				"description": "Placeholder item. Replace after item concepts are finalized.",
				"unit_tag": unit_tag,
				"rarity": rarity,
				"stats": {},
				"cooldown": 0.0,
				"trigger": "none",
				"effect_type": "placeholder",
				"effect_data": {},
				"is_placeholder": true
			})

	return items


# Returns only items belonging to the selected Unit Tags.
static func get_items_for_tags(selected_unit_tags: Array) -> Array[Dictionary]:
	var eligible: Array[Dictionary] = []
	var selected_lookup := {}

	for unit_tag in selected_unit_tags:
		selected_lookup[str(unit_tag)] = true

	for item in get_all_items():
		if selected_lookup.has(str(item["unit_tag"])):
			eligible.append(item)

	return eligible


# Returns the items in one exact Unit Tag + rarity pool.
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


# Basic integrity checks for future editor/debug use.
static func validate_catalogue() -> Array[String]:
	var errors: Array[String] = []
	var seen_ids := {}
	var category_counts := {}

	for item in get_all_items():
		var item_id := str(item["id"])
		var unit_tag := str(item["unit_tag"])
		var rarity := str(item["rarity"])
		var category_key := unit_tag + "|" + rarity

		if seen_ids.has(item_id):
			errors.append("Duplicate item ID: " + item_id)
		seen_ids[item_id] = true

		if not UNIT_TAGS.has(unit_tag):
			errors.append("Unknown Unit Tag on item: " + item_id)
		if not RARITIES.has(rarity):
			errors.append("Unknown rarity on item: " + item_id)

		category_counts[category_key] = int(category_counts.get(category_key, 0)) + 1

	for unit_tag in UNIT_TAGS:
		for rarity in RARITIES:
			var category_key := str(unit_tag) + "|" + str(rarity)
			if int(category_counts.get(category_key, 0)) == 0:
				errors.append("Missing item pool: " + category_key)

	return errors


static func _make_id(unit_tag: String) -> String:
	return unit_tag.to_lower().replace(": ", "_").replace(" ", "_")
