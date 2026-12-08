extends RefCounted

const ItemCatalogue = preload("res://item_catalogue.gd")
const AbilityConditions = preload("res://ability_condition_system.gd")
const BATTLE_SECONDS := 60.0
const STEP_SECONDS := 0.01
const AILMENT_NAMES := ["burn", "bleed", "shock", "poison"]

var elapsed := 0.0
var next_ailment_tick := 1.0
var overtime := false
var overtime_elapsed := 0.0
var overtime_rate_percent := 1.0
var overtime_tick_count := 0
var finished := false
var battle_start_resolved := false
var battle_end_started := false
var winner := ""
var finish_reason := ""
var towers: Array[Dictionary] = []
var chain_resolutions_this_event := 0
var chain_queue: Array[Dictionary] = []
var resolving_chain := false
const CHAIN_SAFETY_BUDGET := 10000


func start_battle(player_item_ids: Array, player_instance_ids: Array = [], instance_data: Dictionary = {}, player_max_hp: float = 800.0) -> void:
	randomize()
	elapsed = 0.0
	next_ailment_tick = 1.0
	overtime = false
	overtime_elapsed = 0.0
	overtime_rate_percent = 1.0
	overtime_tick_count = 0
	finished = false
	battle_start_resolved = false
	battle_end_started = false
	winner = ""
	finish_reason = ""

	# Preserve the exact 3x3 slot positions. Empty slots must not compact the board.
	var player_ids: Array = []
	var normalized_instance_ids: Array = []
	for slot_index in range(9):
		var item_id := str(player_item_ids[slot_index]) if slot_index < player_item_ids.size() else ""
		var definition: Dictionary = ItemCatalogue.get_item_by_id(item_id) if item_id != "" else {}
		if definition.is_empty() or bool(definition.get("is_consumable", false)):
			player_ids.append("")
			normalized_instance_ids.append("")
		else:
			player_ids.append(item_id)
			normalized_instance_ids.append(str(player_instance_ids[slot_index]) if slot_index < player_instance_ids.size() else "")

	var all_items: Array[Dictionary] = []
	for candidate in ItemCatalogue.get_all_items():
		if not bool(candidate.get("is_consumable", false)):
			all_items.append(candidate)
	var enemy_ids: Array = []
	for slot_index in range(9):
		var random_item: Dictionary = all_items[randi_range(0, all_items.size() - 1)]
		enemy_ids.append(str(random_item["id"]))

	towers.clear()
	towers.append(_make_tower("PLAYER", player_ids, normalized_instance_ids, instance_data, player_max_hp))
	towers.append(_make_tower("ENEMY", enemy_ids))


func _make_tower(tower_name: String, item_ids: Array, instance_ids: Array = [], instance_data: Dictionary = {}, initial_max_hp: float = 800.0) -> Dictionary:
	var starting_max_hp := maxf(1.0, initial_max_hp)
	var tower := {
		"name": tower_name,
		"max_hp": starting_max_hp,
		"gold_gained": 0,
		"hp": starting_max_hp,
		"block": 0.0,
		"ailments": {"poison": 0, "burn": 0, "bleed": 0, "shock": 0},
		"items": []
	}
	for slot_index in range(9):
		var item_id := str(item_ids[slot_index])
		if item_id == "":
			tower["items"].append({})
			continue
		var definition: Dictionary = ItemCatalogue.get_item_by_id(item_id)
		if definition.is_empty():
			tower["items"].append({})
			continue
		var instance_id := str(instance_ids[slot_index]) if slot_index < instance_ids.size() else ""
		var saved_instance: Dictionary = instance_data.get(instance_id, {}) if instance_id != "" else {}
		var stats: Dictionary = definition.get("stats", {}).duplicate(true)
		var run_bonuses: Dictionary = saved_instance.get("run_bonus_stats", {})
		for stat_name in run_bonuses:
			stats[stat_name] = float(stats.get(stat_name, 0.0)) + float(run_bonuses[stat_name])
		var item_types: Array = definition.get("item_types", []).duplicate()
		for added_type in saved_instance.get("added_item_types", []):
			if not item_types.has(added_type):
				item_types.append(added_type)
		var cooldown := maxf(1.0, float(stats.get("cooldown", 1.0)))
		tower["items"].append({
			"id": item_id,
			"instance_id": instance_id,
			"name": str(definition.get("name", item_id)),
			"unit_tag": str(definition.get("unit_tag", "")),
			"item_types": item_types,
			"stats": stats,
			"ability": definition.get("ability", {}).duplicate(true),
			"bonus_stats": {},
			"permanent_bonus_stats": {},
			"temporary_bonus_stats": {},
			"run_bonus_stats": {},
			"trigger_count": 0,
			"next_activation_at": cooldown,
			"pending_multicast": 0,
			"next_multicast_at": 0.0,
			"charges": int(stats.get("charges", -1)),
			"max_charges": int(stats.get("charges", -1)),
			"active": int(stats.get("charges", -1)) != 0,
			"shock_delay_total": 0.0
		})
	return tower


func advance(delta: float) -> void:
	if finished or towers.size() != 2:
		return
	var remaining := maxf(0.0, delta)
	while remaining > 0.0 and not finished:
		var step := minf(STEP_SECONDS, remaining)
		remaining -= step
		elapsed += step

		if not overtime and elapsed >= BATTLE_SECONDS:
			overtime = true
			overtime_elapsed = 0.0
			overtime_rate_percent = 1.0

		# Battle Start has priority over every other effect on the first global tick.
		if not battle_start_resolved and elapsed + 0.0001 >= 1.0:
			battle_start_resolved = true
			_resolve_battle_start()
			if finished:
				break

		# Resolve global ailments before attacks at the same timestamp.
		# Ailments applied by those attacks wait for the next global tick.
		if elapsed + 0.0001 >= next_ailment_tick:
			_resolve_ailment_tick()
			next_ailment_tick += 1.0
			if finished:
				break

		_process_attack_events()
		if finished:
			break

		if overtime:
			overtime_elapsed += step
			while overtime_elapsed + 0.0001 >= 1.0 and not finished:
				overtime_elapsed -= 1.0
				overtime_tick_count += 1
				overtime_rate_percent = 1.0 + 5.0 * floor(float(overtime_tick_count - 1) / 10.0)
				_apply_overtime_tick()


func _process_attack_events() -> void:
	for slot_index in range(9):
		for side in range(2):
			var item: Dictionary = towers[side]["items"][slot_index]
			if item.is_empty():
				continue
			if int(item.get("pending_multicast", 0)) <= 0 and not bool(item.get("active", true)):
				continue

			if int(item.get("pending_multicast", 0)) > 0:
				if elapsed + 0.0001 >= float(item.get("next_multicast_at", 0.0)):
					item["shock_delay_total"] = 0.0
					_execute_attack(side, slot_index, item)
					item["pending_multicast"] = int(item["pending_multicast"]) - 1
					item["next_multicast_at"] = float(item["next_multicast_at"]) + 0.1
					towers[side]["items"][slot_index] = item
			elif elapsed + 0.0001 >= float(item.get("next_activation_at", 999999.0)):
				_start_item_activation(side, slot_index, item)
			if finished:
				return


func _start_item_activation(side: int, slot_index: int, item: Dictionary) -> void:
	var cooldown := maxf(1.0, _item_stat(item, "cooldown", 1.0))
	var multicast := maxi(0, int(floor(_item_stat(item, "multicast", 0.0))))
	if int(item.get("charges", -1)) == 0:
		item["active"] = false
		towers[side]["items"][slot_index] = item
		return
	if int(item.get("charges", -1)) > 0:
		item["charges"] = int(item["charges"]) - 1
		if int(item["charges"]) == 0:
			item["active"] = false
	item["next_activation_at"] = elapsed + cooldown
	item["shock_delay_total"] = 0.0
	item["pending_multicast"] = multicast
	item["next_multicast_at"] = elapsed + 0.1
	_execute_attack(side, slot_index, item)
	towers[side]["items"][slot_index] = item


func _execute_attack(side: int, slot_index: int, item: Dictionary) -> void:
	var own_index := side
	var enemy_index := 1 - side
	var ability_type := str(item.get("ability", {}).get("effect_type", ""))
	chain_resolutions_this_event = 0
	var trigger_number := int(item.get("trigger_count", 0)) + 1
	item["trigger_count"] = trigger_number

	var crit_chance := clampf(_item_stat(item, "crit", 0.0), 0.0, 100.0)
	var is_critical := randf() * 100.0 < crit_chance
	var crit_multiplier := maxf(1.1, 2.0 + _item_stat(item, "crit_multiplier", 0.0))
	var base_damage := maxf(0.0, _item_stat(item, "damage", 0.0))
	var damage := base_damage
	if is_critical:
		damage = base_damage + (base_damage * (crit_multiplier - 1.0))

	var dealt := _deal_damage(enemy_index, damage, false)
	var poison_amount := int(maxf(0.0, _item_stat(item, "poison", 0.0)))
	var burn_amount := int(maxf(0.0, _item_stat(item, "burn", 0.0)))
	var bleed_amount := int(maxf(0.0, _item_stat(item, "bleed", 0.0)))
	var shock_amount := int(maxf(0.0, _item_stat(item, "shock", 0.0)))

	if is_critical:
		poison_amount = _critical_ailment_amount(poison_amount, crit_multiplier)
		burn_amount = _critical_ailment_amount(burn_amount, crit_multiplier)
		bleed_amount = _critical_ailment_amount(bleed_amount, crit_multiplier)
		shock_amount = _critical_ailment_amount(shock_amount, crit_multiplier)

	if ability_type != "enemy_poison_ramp_and_chance_self_poison":
		_add_ailment(enemy_index, "poison", poison_amount)
	_add_ailment(enemy_index, "burn", burn_amount)
	if ability_type != "enemy_bleed_ramp_counter_owned_by_self":
		_add_ailment(enemy_index, "bleed", bleed_amount)
	if ability_type != "self_and_enemy_shock_ramp":
		_add_ailment(enemy_index, "shock", shock_amount)

	var heal_amount := _item_stat(item, "heal", 0.0)
	if heal_amount >= 0.0:
		_heal(own_index, heal_amount)
	else:
		_deal_damage(own_index, absf(heal_amount), false)

	var block_amount := maxf(0.0, _item_stat(item, "block", 0.0))
	towers[own_index]["block"] = float(towers[own_index]["block"]) + block_amount

	var lifesteal_percent := maxf(0.0, _item_stat(item, "lifesteal", 0.0))
	if lifesteal_percent > 0.0 and dealt > 0.0:
		_heal(own_index, dealt * lifesteal_percent / 100.0, false)

	if is_critical:
		if ability_type == "bleed_on_crit":
			_add_ailment(enemy_index, "bleed", int(item["ability"].get("bleed", 3)))
		if ability_type == "self_damage_on_crit":
			_add_bonus(item, "damage", float(item["ability"].get("damage_bonus", 3.0)), str(item["ability"].get("duration", "current_battle")))
	else:
		if ability_type == "chance_self_burn_on_non_crit" and randf() * 100.0 < float(item["ability"].get("chance_percent", 5.0)):
			_add_ailment(own_index, "burn", int(item["ability"].get("burn", 1)))

	_apply_activation_ability(own_index, enemy_index, slot_index, item, ability_type)
	towers[own_index]["items"][slot_index] = item
	_check_battle_end()


func _apply_activation_ability(own_index: int, enemy_index: int, slot_index: int, item: Dictionary, ability_type: String, allow_chains: bool = true) -> void:
	if not AbilityConditions.conditions_pass(item.get("ability", {}), towers[own_index], slot_index):
		return
	match ability_type:
		"on_trigger_gain_block":
			towers[own_index]["block"] = float(towers[own_index]["block"]) + float(item["ability"].get("block_bonus", 1.0))
		"left_magic_enemy_poison":
			_add_ailment(enemy_index, "poison", int(item["ability"].get("enemy_poison", 3)))
		"heal_per_enemy_poison":
			var poison_count := int(towers[enemy_index]["ailments"].get("poison", 0))
			var extra_heal := minf(float(poison_count) * float(item["ability"].get("heal_per_stack", 2.0)), float(item["ability"].get("maximum_heal", 6.0)))
			_heal(own_index, extra_heal)
		"restore_right_charge":
			var right_slot := slot_index + 1
			if slot_index % 3 < 2 and right_slot < 9:
				var right_item: Dictionary = towers[own_index]["items"][right_slot]
				if not right_item.is_empty() and int(right_item.get("max_charges", -1)) > 0:
					var previous_charges := int(right_item.get("charges", 0))
					right_item["charges"] = mini(int(right_item.get("max_charges", 0)), previous_charges + int(item["ability"].get("charge_restore", 1)))
					right_item["active"] = int(right_item["charges"]) != 0
					if previous_charges == 0 and int(right_item["charges"]) > 0:
						right_item["next_activation_at"] = elapsed + maxf(1.0, _item_stat(right_item, "cooldown", 1.0))
						right_item["pending_multicast"] = 0
						right_item["shock_delay_total"] = 0.0
					towers[own_index]["items"][right_slot] = right_item
		"heal_if_side_magic":
			if _side_has_type(own_index, slot_index, "Magic"):
				_heal(own_index, float(item["ability"].get("heal", 2.0)))
		"bottom_mascot_multicast":
			var bottom_slot := slot_index + 3
			if bottom_slot < 9 and _slot_has_type(own_index, bottom_slot, "Mascot"):
				_add_bonus(item, "multicast", float(item["ability"].get("multicast_bonus", 1.0)), str(item["ability"].get("duration", "current_battle")))
		"gain_gold":
			towers[own_index]["gold_gained"] = int(towers[own_index].get("gold_gained", 0)) + int(item["ability"].get("gold", 3))
		"shield_if_side_weapon":
			if _side_has_type(own_index, slot_index, "Weapon"):
				towers[own_index]["block"] = float(towers[own_index]["block"]) + float(item["ability"].get("block", 1.0))
		"burn_per_adjacent_tag":
			var matching_tags := _count_matching_positions(own_index, slot_index, ["left", "right"], "unit_tag", str(item["ability"].get("unit_tag", "JP: Gen 4")))
			_add_ailment(enemy_index, "burn", matching_tags * int(item["ability"].get("burn_per_matching_item", 1)))
		"reduce_own_remaining_cooldown":
			item["next_activation_at"] = maxf(elapsed, float(item.get("next_activation_at", elapsed)) - float(item["ability"].get("cooldown_reduction", 0.3)))
		"buff_left_item_damage":
			if slot_index % 3 > 0:
				_add_bonus_to_slot(own_index, slot_index - 1, "damage", float(item["ability"].get("damage_bonus", 10.0)), str(item["ability"].get("duration", "current_battle")))
		
		"adjacent_type_count_shield":
			var matching := 0
			for neighbor in [slot_index + 3, slot_index - 1, slot_index + 1]:
				if _is_valid_adjacent(slot_index, neighbor) and _slot_has_type(own_index, neighbor, "Mascot"):
					matching += 1
			towers[own_index]["block"] = float(towers[own_index]["block"]) + matching * int(item["ability"].get("shield_per_matching_item", 2))
		"self_and_enemy_shock_ramp":
			var enemy_amount := int(item["stats"].get("shock", 2)) + int(item["trigger_count"]) - 1
			var self_amount := int(item["ability"].get("self_initial_shock", 2)) + int(item["trigger_count"]) - 1
			_add_ailment(enemy_index, "shock", enemy_amount)
			_add_ailment(own_index, "shock", self_amount)
		"buff_item_above_crit_chance":
			var above_slot := slot_index - 3
			if above_slot >= 0:
				_add_bonus_to_slot(own_index, above_slot, "crit", float(item["ability"].get("crit_chance_bonus", 5.0)), str(item["ability"].get("duration", "current_battle")))
		"enemy_poison_ramp_and_chance_self_poison":
			var poison_amount := int(item["stats"].get("poison", 2)) + int(item["trigger_count"]) - 1
			_add_ailment(enemy_index, "poison", poison_amount)
			if randf() * 100.0 < float(item["ability"].get("self_poison_chance_percent", 30.0)):
				_add_ailment(own_index, "poison", int(item["ability"].get("self_poison", 1)))
		"left_mascot_self_heal_ramp":
			if slot_index % 3 > 0 and _slot_has_type(own_index, slot_index - 1, "Mascot"):
				_add_bonus(item, "heal", float(item["ability"].get("heal_bonus_each_trigger", 2.0)), str(item["ability"].get("duration", "current_battle")))
		"enemy_bleed_ramp_counter_owned_by_self":
			var bleed_amount := int(item["stats"].get("bleed", 3)) + int(item["trigger_count"]) - 1
			_add_ailment(enemy_index, "bleed", bleed_amount)
		"self_lifesteal_ramp":
			_add_bonus(item, "lifesteal", float(item["ability"].get("lifesteal_bonus_each_trigger", 5.0)), str(item["ability"].get("duration", "current_battle")))
		"flat_self_poison":
			_add_ailment(own_index, "poison", int(item["ability"].get("poison", 1)))

	_check_battle_end()
	if finished or not allow_chains:
		return
	_resolve_chain_targets(own_index, slot_index, item)


func _side_has_type(side: int, slot_index: int, item_type: String) -> bool:
	var left_ok := slot_index % 3 > 0 and _slot_has_type(side, slot_index - 1, item_type)
	var right_ok := slot_index % 3 < 2 and _slot_has_type(side, slot_index + 1, item_type)
	return left_ok or right_ok


func _count_matching_positions(side: int, slot_index: int, positions: Array, field: String, expected: String) -> int:
	var count := 0
	for position in positions:
		var target_slot := -1
		match str(position):
			"left":
				if slot_index % 3 > 0: target_slot = slot_index - 1
			"right":
				if slot_index % 3 < 2: target_slot = slot_index + 1
			"above":
				if slot_index >= 3: target_slot = slot_index - 3
			"below":
				if slot_index < 6: target_slot = slot_index + 3
		if target_slot < 0:
			continue
		var target: Dictionary = towers[side]["items"][target_slot]
		if not target.is_empty() and str(target.get(field, "")) == expected:
			count += 1
	return count


func _resolve_chain_targets(side: int, source_slot: int, source_item: Dictionary) -> void:
	var raw_targets: Array = source_item.get("ability", {}).get("chain_targets", [])
	var targets: Array[int] = []
	for raw_target in raw_targets:
		var target_slot := -1
		if raw_target is int:
			target_slot = int(raw_target)
		else:
			match str(raw_target):
				"left":
					if source_slot % 3 > 0: target_slot = source_slot - 1
				"right":
					if source_slot % 3 < 2: target_slot = source_slot + 1
				"above":
					if source_slot >= 3: target_slot = source_slot - 3
				"below":
					if source_slot < 6: target_slot = source_slot + 3
		if target_slot >= 0 and target_slot < 9 and target_slot != source_slot:
			targets.append(target_slot)
	targets.sort()
	for target_slot in targets:
		chain_queue.append({"side": side, "source_slot": source_slot, "target_slot": target_slot})
	if resolving_chain:
		return
	resolving_chain = true
	while not chain_queue.is_empty() and not finished:
		if chain_resolutions_this_event >= CHAIN_SAFETY_BUDGET:
			chain_queue.clear()
			break
		var next_branch: Dictionary = chain_queue.pop_front()
		_resolve_chain_branch(int(next_branch["side"]), int(next_branch["source_slot"]), int(next_branch["target_slot"]))
	resolving_chain = false
	chain_queue.clear()


func _resolve_chain_branch(side: int, source_slot: int, target_slot: int) -> void:
	if finished or target_slot == source_slot:
		return
	chain_resolutions_this_event += 1
	var target: Dictionary = towers[side]["items"][target_slot]
	if target.is_empty() or not bool(target.get("active", true)):
		return
	if int(target.get("charges", -1)) == 0:
		return
	var ability: Dictionary = target.get("ability", {})
	var trigger := str(ability.get("trigger", "on_activate"))
	if trigger == "battle_start" or trigger == "battle_end":
		return
	if not AbilityConditions.conditions_pass(ability, towers[side], target_slot):
		return
	target["trigger_count"] = int(target.get("trigger_count", 0)) + 1
	_apply_activation_ability(side, 1 - side, target_slot, target, str(ability.get("effect_type", "")))
	towers[side]["items"][target_slot] = target

func _is_valid_adjacent(origin: int, target: int) -> bool:
	if target < 0 or target >= 9:
		return false
	if target == origin + 3:
		return true
	if target == origin - 1 and origin % 3 > 0:
		return true
	if target == origin + 1 and origin % 3 < 2:
		return true
	return false


func _slot_has_type(side: int, slot_index: int, item_type: String) -> bool:
	if slot_index < 0 or slot_index >= 9:
		return false
	var target: Dictionary = towers[side]["items"][slot_index]
	return not target.is_empty() and target.get("item_types", []).has(item_type)


func _item_stat(item: Dictionary, stat_name: String, default_value: float = 0.0) -> float:
	var base_stats: Dictionary = item.get("stats", {})
	var bonus_stats: Dictionary = item.get("bonus_stats", {})
	return float(base_stats.get(stat_name, default_value)) + float(bonus_stats.get(stat_name, 0.0))


func _add_bonus(item: Dictionary, stat_name: String, amount: float, duration: String = "current_battle") -> void:
	var bonuses: Dictionary = item.get("bonus_stats", {})
	bonuses[stat_name] = float(bonuses.get(stat_name, 0.0)) + amount
	item["bonus_stats"] = bonuses

	# Run-long bonuses are exported to the item instance when the battle returns.
	# All other durations are battle-only and are intentionally discarded afterward.
	if duration == "run" or duration == "permanent":
		var permanent: Dictionary = item.get("permanent_bonus_stats", {})
		permanent[stat_name] = float(permanent.get(stat_name, 0.0)) + amount
		item["permanent_bonus_stats"] = permanent
	else:
		var temporary: Dictionary = item.get("temporary_bonus_stats", {})
		temporary[stat_name] = float(temporary.get(stat_name, 0.0)) + amount
		item["temporary_bonus_stats"] = temporary


func _add_bonus_to_slot(side: int, slot_index: int, stat_name: String, amount: float, duration: String = "current_battle") -> void:
	if slot_index < 0 or slot_index >= 9:
		return
	var target: Dictionary = towers[side]["items"][slot_index]
	if target.is_empty():
		return
	_add_bonus(target, stat_name, amount, duration)
	towers[side]["items"][slot_index] = target


func _add_ailment(side: int, ailment: String, amount: int) -> void:
	if amount <= 0:
		return
	var ailments: Dictionary = towers[side]["ailments"]
	ailments[ailment] = int(ailments.get(ailment, 0)) + amount
	towers[side]["ailments"] = ailments


func _critical_ailment_amount(base_amount: int, multiplier: float) -> int:
	if base_amount <= 0:
		return 0
	return int(ceil(float(base_amount) * multiplier))


func _deal_damage(side: int, amount: float, bypass_block: bool) -> float:
	var damage := maxf(0.0, amount)
	var absorbed := 0.0
	if not bypass_block:
		absorbed = minf(float(towers[side]["block"]), damage)
		towers[side]["block"] = maxf(0.0, float(towers[side]["block"]) - absorbed)
	var hp_damage := damage - absorbed
	towers[side]["hp"] = maxf(0.0, float(towers[side]["hp"]) - hp_damage)
	return damage


func _heal(side: int, amount: float, allow_overcap: bool = true) -> void:
	if amount <= 0.0:
		return
	var max_hp := float(towers[side]["max_hp"])
	var cap := max_hp * (1.5 if allow_overcap else 1.0)
	towers[side]["hp"] = minf(cap, float(towers[side]["hp"]) + amount)


func _resolve_ailment_tick() -> void:
	# Burn and Bleed trigger on the same global tick. Sum their damage into
	# one Block-consuming packet per tower, then decrement each stack counter.
	# Resolve both towers before checking defeat so same-tick double defeat
	# still awards the player the win.
	for side in range(2):
		var burn_stacks := int(towers[side]["ailments"]["burn"])
		var bleed_stacks := int(towers[side]["ailments"]["bleed"])
		var combined_damage := burn_stacks + bleed_stacks
		if combined_damage > 0:
			_deal_damage(side, float(combined_damage), false)
		if burn_stacks > 0:
			towers[side]["ailments"]["burn"] = burn_stacks - 1
		if bleed_stacks > 0:
			towers[side]["ailments"]["bleed"] = bleed_stacks - 1

		# Each active Shock stack adds 0.01 seconds to every item launch timer.
		var shock_stacks := int(towers[side]["ailments"]["shock"])
		if shock_stacks > 0:
			var delay := float(shock_stacks) * 0.01
			for item_index in range(9):
				var item: Dictionary = towers[side]["items"][item_index]
				if item.is_empty():
					continue
				var activation_time := float(item.get("next_activation_at", elapsed))
				item["next_activation_at"] = maxf(activation_time, elapsed) + delay
				if int(item.get("pending_multicast", 0)) > 0:
					var multicast_time := float(item.get("next_multicast_at", elapsed))
					item["next_multicast_at"] = maxf(multicast_time, elapsed) + delay
				item["shock_delay_total"] = float(item.get("shock_delay_total", 0.0)) + delay
				towers[side]["items"][item_index] = item
			towers[side]["ailments"]["shock"] = shock_stacks - 1

	_check_battle_end()
	if finished:
		return

	# Poison resolves last and bypasses Block.
	for side in range(2):
		var poison_stacks := int(towers[side]["ailments"]["poison"])
		if poison_stacks > 0:
			_deal_damage(side, float(poison_stacks), true)
			towers[side]["ailments"]["poison"] = poison_stacks - 1

	_check_battle_end()


func _apply_overtime_tick() -> void:
	# Each tower loses a percentage of its current HP, calculated from the
	# HP it has immediately before this overtime tick. Apply to both towers
	# before checking the result so simultaneous defeat is handled together.
	for side in range(2):
		var current_hp := float(towers[side]["hp"])
		var damage := current_hp * overtime_rate_percent / 100.0
		_deal_damage(side, damage, false)
	_check_battle_end()


func _resolve_battle_start() -> void:
	# Player activates first, then Enemy; each side resolves Slot 1 through Slot 9.
	for side in range(2):
		for slot_index in range(9):
			if finished:
				return
			var item: Dictionary = towers[side]["items"][slot_index]
			if item.is_empty():
				continue
			var ability: Dictionary = item.get("ability", {})
			var trigger := _normalize_trigger(str(ability.get("trigger", "")))
			if trigger != "battle_start":
				continue
			if not AbilityConditions.conditions_pass(ability, towers[side], slot_index):
				continue
			item["trigger_count"] = int(item.get("trigger_count", 0)) + 1
			_apply_activation_ability(side, 1 - side, slot_index, item, str(ability.get("effect_type", "")), false)
			towers[side]["items"][slot_index] = item


func _normalize_trigger(trigger: String) -> String:
	var normalized := trigger.to_lower().strip_edges().replace(" ", "_")
	if normalized.begins_with("on_"):
		normalized = normalized.substr(3)
	return normalized


func _apply_battle_end_ability(side: int, slot_index: int, item: Dictionary, trigger: String) -> void:
	var ability: Dictionary = item.get("ability", {})
	if not AbilityConditions.conditions_pass(ability, towers[side], slot_index):
		return
	item["trigger_count"] = int(item.get("trigger_count", 0)) + 1

	# Battle End is deliberately restricted to Maximum HP and permanent stat buffs.
	if ability.has("max_hp_bonus"):
		_change_max_hp(side, float(ability.get("max_hp_bonus", 0.0)))
	var permanent_buffs: Dictionary = ability.get("permanent_buffs", {})
	for stat_name in permanent_buffs:
		_add_bonus(item, str(stat_name), float(permanent_buffs[stat_name]), "permanent")
	towers[side]["items"][slot_index] = item


func _change_max_hp(side: int, amount: float) -> void:
	if is_zero_approx(amount):
		return
	var old_max := float(towers[side]["max_hp"])
	var new_max := maxf(1.0, old_max + amount)
	var actual_change := new_max - old_max
	towers[side]["max_hp"] = new_max
	var new_hp := float(towers[side]["hp"]) + actual_change
	var overcap_limit := new_max * 1.5
	towers[side]["hp"] = clampf(new_hp, 0.0, overcap_limit)


func _check_battle_end() -> void:
	if finished or battle_end_started:
		return
	var player_dead := float(towers[0]["hp"]) <= 0.0
	var enemy_dead := float(towers[1]["hp"]) <= 0.0
	if player_dead and enemy_dead:
		_finish("PLAYER", "Both towers reached 0 HP at the same resolution.")
	elif enemy_dead:
		_finish("PLAYER", "Enemy Siege reached 0 HP.")
	elif player_dead:
		_finish("ENEMY", "Your Siege reached 0 HP.")


func _finish(result: String, reason: String) -> void:
	if battle_end_started or finished:
		return
	battle_end_started = true
	winner = result
	finish_reason = reason

	# Cancel all unresolved normal-combat work before Battle End abilities.
	chain_queue.clear()
	resolving_chain = false
	for side in range(2):
		for slot_index in range(9):
			var pending_item: Dictionary = towers[side]["items"][slot_index]
			if pending_item.is_empty():
				continue
			pending_item["pending_multicast"] = 0
			towers[side]["items"][slot_index] = pending_item

	# Paired slot order: Player 1, Enemy 1, Player 2, Enemy 2 ... Slot 9.
	for slot_index in range(9):
		for side in range(2):
			var item: Dictionary = towers[side]["items"][slot_index]
			if item.is_empty():
				continue
			var ability: Dictionary = item.get("ability", {})
			var trigger := _normalize_trigger(str(ability.get("trigger", "")))
			var qualifies := trigger == "battle_end"
			if trigger == "battle_win":
				qualifies = (side == 0 and winner == "PLAYER") or (side == 1 and winner == "ENEMY")
			elif trigger == "battle_lose":
				qualifies = (side == 0 and winner == "ENEMY") or (side == 1 and winner == "PLAYER")
			if qualifies:
				_apply_battle_end_ability(side, slot_index, item, trigger)

	finished = true


func get_time_text() -> String:
	if not overtime:
		return "TIME  %02d" % maxi(0, int(ceil(BATTLE_SECONDS - elapsed)))
	return "OVERTIME  +%02d  •  %.0f%% CURRENT HP / SEC" % [int(elapsed - BATTLE_SECONDS), overtime_rate_percent]


func get_tower_summary(side: int) -> Dictionary:
	if towers.size() != 2 or side < 0 or side > 1:
		return {}
	return towers[side]


func get_battle_status() -> String:
	if not finished:
		return "BATTLE IN PROGRESS"
	return "%s WINS — %s" % [winner, finish_reason]
