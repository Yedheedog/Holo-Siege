extends RefCounted
class_name AbilityConditionSystem

# Reusable condition evaluator for item abilities. Empty required slots fail.
# A condition can set "negate": true to implement NOT.
# "logic" on the ability is AND by default, or OR.
static func conditions_pass(ability: Dictionary, tower: Dictionary, source_slot: int) -> bool:
	var conditions: Array = ability.get("conditions", [])
	if conditions.is_empty():
		return true
	var logic := str(ability.get("logic", "AND")).to_upper()
	var matches := 0
	for condition in conditions:
		if not condition is Dictionary:
			continue
		var result := _condition_matches(condition, tower, source_slot)
		if bool(condition.get("negate", false)):
			result = not result
		if result:
			matches += 1
			if logic == "OR":
				return true
		elif logic != "OR":
			return false
	return matches > 0 if logic == "OR" else true


static func _condition_matches(condition: Dictionary, tower: Dictionary, source_slot: int) -> bool:
	if condition.has("empty_slots"):
		return _compare(_empty_slot_count(tower), str(condition.get("operator", ">=")), float(condition["empty_slots"]))
	if condition.has("count_item_type"):
		return _compare(_board_count(tower, "item_types", str(condition["count_item_type"])), str(condition.get("operator", ">=")), float(condition.get("value", 1)))
	if condition.has("count_unit_tag"):
		return _compare(_board_count(tower, "unit_tag", str(condition["count_unit_tag"])), str(condition.get("operator", ">=")), float(condition.get("value", 1)))
	if condition.has("trigger_count"):
		var source: Dictionary = tower["items"][source_slot]
		return _compare(float(source.get("trigger_count", 0)), str(condition.get("operator", ">=")), float(condition["trigger_count"]))
	var positions := _resolve_positions(str(condition.get("position", condition.get("target", "self"))), source_slot)
	if condition.has("tower_stat"):
		var stat_name := str(condition["tower_stat"])
		var stat_value := float(tower.get(stat_name, 0.0))
		return _compare(stat_value, str(condition.get("operator", ">=")), float(condition.get("value", 0)))
	if condition.has("hp_percent"):
		var max_hp := maxf(1.0, float(tower.get("max_hp", 1.0)))
		var hp_percent := float(tower.get("hp", 0.0)) / max_hp * 100.0
		return _compare(hp_percent, str(condition.get("operator", ">=")), float(condition["hp_percent"]))
	if condition.has("tower_ailment"):
		var ailments: Dictionary = tower.get("ailments", {})
		var ailment_value := float(ailments.get(str(condition["tower_ailment"]), 0))
		return _compare(ailment_value, str(condition.get("operator", ">=")), float(condition.get("value", 0)))
	for target_slot in positions:
		if target_slot < 0 or target_slot >= 9:
			continue
		var item: Dictionary = tower["items"][target_slot]
		if item.is_empty():
			continue
		var item_types: Array = item.get("item_types", [])
		if condition.has("item_type") and not item_types.has(str(condition["item_type"])):
			continue
		var all_types: Array = condition.get("item_types_all", [])
		var has_all_types := true
		for required_type in all_types:
			if not item_types.has(str(required_type)):
				has_all_types = false
				break
		if not has_all_types:
			continue
		var any_types: Array = condition.get("item_types_any", [])
		if not any_types.is_empty():
			var has_any_type := false
			for possible_type in any_types:
				if item_types.has(str(possible_type)):
					has_any_type = true
					break
			if not has_any_type:
				continue
		if condition.has("unit_tag") and str(item.get("unit_tag", "")) != str(condition["unit_tag"]):
			continue
		if condition.has("stat"):
			var stats: Dictionary = item.get("stats", {})
			var bonuses: Dictionary = item.get("bonus_stats", {})
			var stat_value := float(stats.get(str(condition["stat"]), 0.0)) + float(bonuses.get(str(condition["stat"]), 0.0)) + float(item.get("run_bonus_stats", {}).get(str(condition["stat"]), 0.0))
			if not _compare(stat_value, str(condition.get("operator", ">=")), float(condition.get("value", 0))):
				continue
		if condition.has("charges_state"):
			var charge_value := int(item.get("charges", -1))
			var state := str(condition["charges_state"])
			if state == "remaining" and charge_value == 0:
				continue
			if state == "empty" and charge_value != 0:
				continue
		if condition.has("active") and bool(item.get("active", true)) != bool(condition["active"]):
			continue
		if condition.has("buff_stat"):
			var buff_name := str(condition["buff_stat"])
			var buff_kind := str(condition.get("buff_kind", "any"))
			var bonus: Dictionary = item.get("bonus_stats", {})
			var permanent: Dictionary = item.get("permanent_bonus_stats", {})
			var temporary: Dictionary = item.get("temporary_bonus_stats", {})
			var has_buff := false
			if buff_kind == "permanent":
				has_buff = float(permanent.get(buff_name, 0.0)) != 0.0
			elif buff_kind == "temporary":
				has_buff = float(temporary.get(buff_name, 0.0)) != 0.0
			else:
				has_buff = float(bonus.get(buff_name, 0.0)) != 0.0
			if not has_buff:
				continue
		return true
	return false


static func _resolve_positions(position: String, source_slot: int) -> Array[int]:
	var result: Array[int] = []
	match position:
		"self":
			result.append(source_slot)
		"left", "immediately_left":
			if source_slot % 3 > 0: result.append(source_slot - 1)
		"right", "immediately_right":
			if source_slot % 3 < 2: result.append(source_slot + 1)
		"above", "immediately_above":
			if source_slot >= 3: result.append(source_slot - 3)
		"below", "immediately_below":
			if source_slot < 6: result.append(source_slot + 3)
		"adjacent":
			if source_slot >= 3: result.append(source_slot - 3)
			if source_slot < 6: result.append(source_slot + 3)
			if source_slot % 3 > 0: result.append(source_slot - 1)
			if source_slot % 3 < 2: result.append(source_slot + 1)
	return result


static func _empty_slot_count(tower: Dictionary) -> int:
	var count := 0
	for item in tower.get("items", []):
		if item.is_empty():
			count += 1
	return count


static func _board_count(tower: Dictionary, field: String, expected: String) -> int:
	var count := 0
	for item in tower.get("items", []):
		if item.is_empty():
			continue
		if field == "item_types":
			if item.get("item_types", []).has(expected):
				count += 1
		elif str(item.get(field, "")) == expected:
			count += 1
	return count


static func _compare(actual: float, operator: String, expected: float) -> bool:
	match operator:
		">":
			return actual > expected
		">=":
			return actual >= expected
		"<":
			return actual < expected
		"<=":
			return actual <= expected
		"==", "=":
			return is_equal_approx(actual, expected)
		"!=":
			return not is_equal_approx(actual, expected)
	return false
