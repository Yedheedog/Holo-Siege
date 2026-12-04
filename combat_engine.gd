extends RefCounted

const ItemCatalogue = preload("res://item_catalogue.gd")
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
var winner := ""
var finish_reason := ""
var towers: Array[Dictionary] = []


func start_battle(player_item_ids: Array) -> void:
	randomize()
	elapsed = 0.0
	next_ailment_tick = 1.0
	overtime = false
	overtime_elapsed = 0.0
	overtime_rate_percent = 1.0
	overtime_tick_count = 0
	finished = false
	winner = ""
	finish_reason = ""

	var player_ids: Array = []
	for item_id in player_item_ids:
		if str(item_id) != "" and not ItemCatalogue.get_item_by_id(str(item_id)).is_empty():
			player_ids.append(str(item_id))
	while player_ids.size() < 9:
		player_ids.append("")
	if player_ids.size() > 9:
		player_ids.resize(9)

	var all_items := ItemCatalogue.get_all_items()
	var enemy_ids: Array = []
	for slot_index in range(9):
		var random_item: Dictionary = all_items[randi_range(0, all_items.size() - 1)]
		enemy_ids.append(str(random_item["id"]))

	towers.clear()
	towers.append(_make_tower("PLAYER", player_ids))
	towers.append(_make_tower("ENEMY", enemy_ids))


func _make_tower(tower_name: String, item_ids: Array) -> Dictionary:
	var tower := {
		"name": tower_name,
		"max_hp": 800.0,
		"hp": 800.0,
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
		var stats: Dictionary = definition.get("stats", {}).duplicate(true)
		var cooldown := maxf(1.0, float(stats.get("cooldown", 1.0)))
		tower["items"].append({
			"id": item_id,
			"name": str(definition.get("name", item_id)),
			"unit_tag": str(definition.get("unit_tag", "")),
			"item_types": definition.get("item_types", []).duplicate(),
			"stats": stats,
			"ability": definition.get("ability", {}).duplicate(true),
			"bonus_stats": {},
			"trigger_count": 0,
			"next_activation_at": cooldown,
			"pending_multicast": 0,
			"next_multicast_at": 0.0,
			"charges": -1,
			"max_charges": -1,
			"active": true,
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
			if item.is_empty() or not bool(item.get("active", true)):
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
		if ability_type == "self_damage_on_crit":
			_add_bonus(item, "damage", float(item["ability"].get("damage_bonus", 3.0)))
	else:
		if ability_type == "chance_self_burn_on_non_crit" and randf() * 100.0 < float(item["ability"].get("chance_percent", 5.0)):
			_add_ailment(own_index, "burn", int(item["ability"].get("burn", 1)))

	_apply_activation_ability(own_index, enemy_index, slot_index, item, ability_type)
	towers[own_index]["items"][slot_index] = item
	_check_battle_end()


func _apply_activation_ability(own_index: int, enemy_index: int, slot_index: int, item: Dictionary, ability_type: String) -> void:
	match ability_type:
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
				_add_bonus_to_slot(own_index, above_slot, "crit", float(item["ability"].get("crit_chance_bonus", 5.0)))
		"enemy_poison_ramp_and_chance_self_poison":
			var poison_amount := int(item["stats"].get("poison", 2)) + int(item["trigger_count"]) - 1
			_add_ailment(enemy_index, "poison", poison_amount)
			if randf() * 100.0 < float(item["ability"].get("self_poison_chance_percent", 30.0)):
				_add_ailment(own_index, "poison", int(item["ability"].get("self_poison", 1)))
		"left_mascot_self_heal_ramp":
			if slot_index % 3 > 0 and _slot_has_type(own_index, slot_index - 1, "Mascot"):
				_add_bonus(item, "heal", float(item["ability"].get("heal_bonus_each_trigger", 2.0)))
		"enemy_bleed_ramp_counter_owned_by_self":
			var bleed_amount := int(item["stats"].get("bleed", 3)) + int(item["trigger_count"]) - 1
			_add_ailment(enemy_index, "bleed", bleed_amount)
		"self_lifesteal_ramp":
			_add_bonus(item, "lifesteal", float(item["ability"].get("lifesteal_bonus_each_trigger", 5.0)))
		"flat_self_poison":
			_add_ailment(own_index, "poison", int(item["ability"].get("poison", 1)))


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


func _add_bonus(item: Dictionary, stat_name: String, amount: float) -> void:
	var bonuses: Dictionary = item.get("bonus_stats", {})
	bonuses[stat_name] = float(bonuses.get(stat_name, 0.0)) + amount
	item["bonus_stats"] = bonuses


func _add_bonus_to_slot(side: int, slot_index: int, stat_name: String, amount: float) -> void:
	if slot_index < 0 or slot_index >= 9:
		return
	var target: Dictionary = towers[side]["items"][slot_index]
	if target.is_empty():
		return
	_add_bonus(target, stat_name, amount)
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


func _check_battle_end() -> void:
	if finished:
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
	finished = true
	winner = result
	finish_reason = reason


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
