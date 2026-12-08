extends Control

const ItemCatalogue = preload("res://item_catalogue.gd")

var offers: Array[String] = []
var backpack: Array[String] = []
var siege: Array[String] = ["", "", "", "", "", "", "", "", ""]
var shop_frozen := false
var player_level := 1
var starting_gold := 69
var current_xp := 0
var shop_day := 1
var rerolls_this_shop := 0
const GOLD_PER_XP := 1.0
var backpack_open := false
var backpack_instance_ids: Array[String] = []
var siege_instance_ids: Array[String] = ["", "", "", "", "", "", "", "", ""]
var item_instances: Dictionary = {}
var next_instance_id := 1
var press_active := false
var press_elapsed := 0.0
var press_source_kind := ""
var press_source_index := -1
var press_source_item_id := ""
var press_source_instance_id := ""
var pointer_position := Vector2.ZERO
var drag_active := false
var drag_preview: Label
var detail_panel: Panel
var detail_label: Label
var sell_button: Button
var detail_instance_id := ""

var offer_buttons: Array[Button] = []
var siege_buttons: Array[Button] = []
var backpack_buttons: Array[Button] = []
var status_label: Label
var freeze_button: Button
var level_label: Label
var backpack_panel: Panel
var backpack_grid: GridContainer

func _ready() -> void:
	set_process(true)
	randomize()
	_load_saved_state()
	_sanitize_saved_items()
	_process_battle_return()
	if bool(get_tree().root.get_meta("holo_siege_endless_choice_pending", false)):
		_build_endless_choice_screen()
		return
	if bool(get_tree().root.get_meta("holo_siege_run_ended", false)):
		_build_run_end_screen()
		return
	if offers.is_empty():
		_generate_offers()
	_build_screen()


func _load_saved_state() -> void:
	var root := get_tree().root
	if root.has_meta("holo_siege_shop_offers"):
		offers = root.get_meta("holo_siege_shop_offers")
	if root.has_meta("holo_siege_backpack"):
		backpack = root.get_meta("holo_siege_backpack")
	if root.has_meta("holo_siege_board"):
		siege = root.get_meta("holo_siege_board")
	if root.has_meta("holo_siege_shop_frozen"):
		shop_frozen = root.get_meta("holo_siege_shop_frozen")
	if root.has_meta("holo_siege_player_level"):
		player_level = int(root.get_meta("holo_siege_player_level"))
	if root.has_meta("holo_siege_gold"):
		starting_gold = int(root.get_meta("holo_siege_gold"))
	if root.has_meta("holo_siege_current_xp"):
		current_xp = int(root.get_meta("holo_siege_current_xp"))
	if root.has_meta("holo_siege_shop_day"):
		shop_day = int(root.get_meta("holo_siege_shop_day"))
	if root.has_meta("holo_siege_rerolls_this_shop"):
		rerolls_this_shop = int(root.get_meta("holo_siege_rerolls_this_shop"))
	for value in root.get_meta("holo_siege_backpack_instance_ids", []):
		backpack_instance_ids.append(str(value))
	var saved_board_ids: Array = root.get_meta("holo_siege_board_instance_ids", [])
	if not saved_board_ids.is_empty():
		siege_instance_ids.clear()
		for value in saved_board_ids:
			siege_instance_ids.append(str(value))
	item_instances = root.get_meta("holo_siege_item_instances", {})
	next_instance_id = int(root.get_meta("holo_siege_next_instance_id", 1))


func _save_state() -> void:
	var root := get_tree().root
	root.set_meta("holo_siege_shop_offers", offers)
	root.set_meta("holo_siege_backpack", backpack)
	root.set_meta("holo_siege_board", siege)
	root.set_meta("holo_siege_shop_frozen", shop_frozen)
	root.set_meta("holo_siege_player_level", player_level)
	root.set_meta("holo_siege_gold", starting_gold)
	root.set_meta("holo_siege_current_xp", current_xp)
	root.set_meta("holo_siege_shop_day", shop_day)
	root.set_meta("holo_siege_rerolls_this_shop", rerolls_this_shop)
	root.set_meta("holo_siege_backpack_instance_ids", backpack_instance_ids)
	root.set_meta("holo_siege_board_instance_ids", siege_instance_ids)
	root.set_meta("holo_siege_item_instances", item_instances)
	root.set_meta("holo_siege_next_instance_id", next_instance_id)


func _process_battle_return() -> void:
	var root := get_tree().root
	if not bool(root.get_meta("holo_siege_battle_return_pending", false)):
		return
	root.set_meta("holo_siege_battle_return_pending", false)

	# Apply run-long bonuses to their owning item instances before saving the Shop Phase.
	var battle_permanent_bonuses: Dictionary = root.get_meta("holo_siege_battle_permanent_bonuses", {})
	for instance_id in battle_permanent_bonuses:
		if not item_instances.has(instance_id):
			continue
		var instance_data: Dictionary = item_instances[instance_id]
		var run_bonuses: Dictionary = instance_data.get("run_bonus_stats", {}).duplicate(true)
		var earned_bonuses: Dictionary = battle_permanent_bonuses[instance_id]
		for stat_name in earned_bonuses:
			run_bonuses[stat_name] = float(run_bonuses.get(stat_name, 0.0)) + float(earned_bonuses[stat_name])
		instance_data["run_bonus_stats"] = run_bonuses
		item_instances[instance_id] = instance_data
	root.set_meta("holo_siege_battle_permanent_bonuses", {})

	var last_winner := str(root.get_meta("holo_siege_last_battle_winner", ""))
	_apply_ranked_endless_result(last_winner)
	starting_gold += int(root.get_meta("holo_siege_battle_gold_gained", 0))
	root.set_meta("holo_siege_battle_gold_gained", 0)
	if last_winner == "PLAYER":
		current_xp += 15
	elif last_winner == "ENEMY":
		current_xp += 11
	root.set_meta("holo_siege_last_battle_winner", "")
	while current_xp >= _max_xp_for_level():
		current_xp -= _max_xp_for_level()
		player_level += 1
	shop_day += 1
	var income := 40 + (5 * player_level)
	starting_gold += income
	rerolls_this_shop = 0
	# A completed run shows its result instead of generating another shop.
	if not bool(root.get_meta("holo_siege_run_ended", false)):
		# Keep the current offers for the next Shop Phase only while frozen.
		# Unfreezing never changes offers; the player must manually reroll.
		if not shop_frozen:
			_generate_offers()
	_save_state()


func _apply_ranked_endless_result(winner: String) -> void:
	var root := get_tree().root
	var mode := str(root.get_meta("holo_siege_run_mode", "RANKED"))
	var wins := int(root.get_meta("holo_siege_ranked_wins", 0))
	var lives := int(root.get_meta("holo_siege_run_lives", 5))

	if mode == "RANKED":
		if winner == "PLAYER":
			wins += 1
			if wins >= 10:
				root.set_meta("holo_siege_endless_choice_pending", true)
				root.set_meta("holo_siege_ranked_result_pending", "RANKED_COMPLETED")
		elif winner == "ENEMY":
			lives = max(0, lives - 1)
			if lives == 0:
				root.set_meta("holo_siege_ranked_result_pending", "RANKED_FAILED")
				root.set_meta("holo_siege_run_ended", true)
	elif mode == "ENDLESS" and winner == "ENEMY":
		lives = max(0, lives - 1)
		if lives == 0:
			root.set_meta("holo_siege_run_ended", true)

	root.set_meta("holo_siege_run_mode", mode)
	root.set_meta("holo_siege_ranked_wins", wins)
	root.set_meta("holo_siege_run_lives", lives)


func _run_status_text() -> String:
	var root := get_tree().root
	var mode := str(root.get_meta("holo_siege_run_mode", "RANKED"))
	var wins := int(root.get_meta("holo_siege_ranked_wins", 0))
	var lives := int(root.get_meta("holo_siege_run_lives", 5))
	if mode == "RANKED":
		return "RANKED  •  WINS %d/10  •  LIVES %d/5" % [wins, lives]
	return "ENDLESS  •  RANKED WINS %d  •  LIVES %d/5" % [wins, lives]


func _build_endless_choice_screen() -> void:
	var root := get_tree().root
	var background := TextureRect.new()
	background.texture = load("res://bg.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.055, 0.90)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layout.offset_left = -360
	layout.offset_top = -150
	layout.offset_right = 360
	layout.offset_bottom = 150
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 18)
	add_child(layout)

	var title := Label.new()
	title.text = "RANKED COMPLETE!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	_apply_font(title)
	layout.add_child(title)

	var detail := Label.new()
	detail.text = "You won 10 Ranked battles!\nYou have %d lives remaining.\nWould you like to continue into Endless?" % int(root.get_meta("holo_siege_run_lives", 5))
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 20)
	_apply_font(detail)
	layout.add_child(detail)

	var continue_button := Button.new()
	continue_button.text = "CONTINUE TO ENDLESS"
	continue_button.custom_minimum_size = Vector2(300, 56)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.pressed.connect(_on_continue_to_endless_pressed)
	layout.add_child(continue_button)

	var exit_button := Button.new()
	exit_button.text = "EXIT TO MAIN MENU"
	exit_button.custom_minimum_size = Vector2(300, 56)
	exit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	exit_button.pressed.connect(_on_exit_after_ranked_pressed)
	layout.add_child(exit_button)


func _on_continue_to_endless_pressed() -> void:
	var root := get_tree().root
	root.set_meta("holo_siege_run_mode", "ENDLESS")
	root.set_meta("holo_siege_endless_choice_pending", false)
	_save_state()
	_build_screen()


func _on_exit_after_ranked_pressed() -> void:
	var root := get_tree().root
	root.set_meta("holo_siege_endless_choice_pending", false)
	root.set_meta("holo_siege_run_ended", true)
	get_tree().change_scene_to_file("res://main_menu.tscn")


func _build_run_end_screen() -> void:
	var root := get_tree().root
	var result := str(root.get_meta("holo_siege_ranked_result_pending", ""))
	var title_text := "RANKED RUN FAILED" if result == "RANKED_FAILED" else "ENDLESS RUN COMPLETE"
	var detail_text := "You ran out of lives before reaching 10 Ranked wins.\nRanked result is pending server verification." if result == "RANKED_FAILED" else "You ran out of lives in Endless.\nYour Ranked completion result remains pending server verification."

	var background := TextureRect.new()
	background.texture = load("res://bg.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.055, 0.90)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layout.offset_left = -360
	layout.offset_top = -130
	layout.offset_right = 360
	layout.offset_bottom = 130
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 18)
	add_child(layout)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	_apply_font(title)
	layout.add_child(title)

	var detail := Label.new()
	detail.text = detail_text + "\nFinal Ranked wins: %d/10  •  Lives: %d/5" % [
		int(root.get_meta("holo_siege_ranked_wins", 0)),
		int(root.get_meta("holo_siege_run_lives", 0))
	]
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 19)
	_apply_font(detail)
	layout.add_child(detail)

	var menu_button := Button.new()
	menu_button.text = "RETURN TO MAIN MENU"
	menu_button.custom_minimum_size = Vector2(280, 54)
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_button.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://main_menu.tscn")
	)
	layout.add_child(menu_button)


func _max_xp_for_level() -> int:
	return 56 + (4 * player_level)


func _remaining_xp() -> int:
	return max(0, _max_xp_for_level() - current_xp)


func _current_reroll_cost() -> int:
	if rerolls_this_shop < 15:
		return 3
	return 3 + (2 * (rerolls_this_shop - 14))


func _generate_offers() -> void:
	offers.clear()
	var selected_tags: Array = get_tree().root.get_meta("holo_siege_selected_unit_tags", [])
	var eligible_items: Array[Dictionary] = ItemCatalogue.get_items_for_tags(selected_tags)

	if eligible_items.is_empty():
		return

	eligible_items.shuffle()
	var offer_count: int = min(10, eligible_items.size())
	for i in range(offer_count):
		offers.append(str(eligible_items[i]["id"]))


func _sanitize_saved_items() -> void:
	# Remove invalid offers individually; never discard valid owned inventory.
	for i in range(offers.size() - 1, -1, -1):
		if ItemCatalogue.get_item_by_id(offers[i]).is_empty():
			offers.remove_at(i)

	# The Siege always has exactly nine item and instance slots.
	while siege.size() < 9:
		siege.append("")
	while siege.size() > 9:
		siege.remove_at(siege.size() - 1)
	while siege_instance_ids.size() < 9:
		siege_instance_ids.append("")
	while siege_instance_ids.size() > 9:
		siege_instance_ids.remove_at(siege_instance_ids.size() - 1)

	# Keep backpack item IDs and instance IDs aligned.
	while backpack_instance_ids.size() < backpack.size():
		backpack_instance_ids.append("")
	while backpack_instance_ids.size() > backpack.size():
		backpack_instance_ids.remove_at(backpack_instance_ids.size() - 1)

	var used_instance_ids: Dictionary = {}

	# Recover backpack entries without losing valid items or existing bonuses.
	for i in range(backpack.size() - 1, -1, -1):
		var item_id := str(backpack[i])
		if ItemCatalogue.get_item_by_id(item_id).is_empty():
			backpack.remove_at(i)
			backpack_instance_ids.remove_at(i)
			continue
		var instance_id := str(backpack_instance_ids[i])
		if instance_id == "" or used_instance_ids.has(instance_id):
			# A missing or duplicate ID has no safely attributable per-item data.
			# Create clean defaults rather than copying another item's bonuses or price.
			instance_id = _create_recovered_instance()
		else:
			_ensure_item_instance(instance_id)
		used_instance_ids[instance_id] = true
		backpack_instance_ids[i] = instance_id

	# Recover Siege entries in the same way. Empty slots must never own an instance.
	for i in range(siege.size()):
		var item_id := str(siege[i])
		if item_id == "":
			siege_instance_ids[i] = ""
			continue
		if ItemCatalogue.get_item_by_id(item_id).is_empty():
			siege[i] = ""
			siege_instance_ids[i] = ""
			continue
		var instance_id := str(siege_instance_ids[i])
		if instance_id == "" or used_instance_ids.has(instance_id):
			# A missing or duplicate ID has no safely attributable per-item data.
			# Create clean defaults rather than copying another item's bonuses or price.
			instance_id = _create_recovered_instance()
		else:
			_ensure_item_instance(instance_id)
		used_instance_ids[instance_id] = true
		siege_instance_ids[i] = instance_id

	# Drop orphaned records so stale IDs cannot be mistaken for owned items.
	for instance_id in item_instances.keys():
		if not used_instance_ids.has(str(instance_id)):
			item_instances.erase(instance_id)

	# Persist repaired IDs immediately so recovery is stable across reloads.
	_save_state()


func _ensure_item_instance(instance_id: String) -> void:
	var raw_data: Variant = item_instances.get(instance_id, {})
	var instance_data: Dictionary = raw_data if raw_data is Dictionary else {}
	var recovery_warnings: Variant = instance_data.get("recovery_warnings", [])
	if not recovery_warnings is Array:
		recovery_warnings = []

	if not instance_data.has("run_bonus_stats") or not instance_data.get("run_bonus_stats", {}) is Dictionary:
		instance_data["run_bonus_stats"] = {}
		_append_recovery_warning(recovery_warnings, "Saved run bonuses were missing or invalid and could not be restored.")
	if not instance_data.has("added_item_types") or not instance_data.get("added_item_types", []) is Array:
		instance_data["added_item_types"] = []
		_append_recovery_warning(recovery_warnings, "Saved added item types were missing or invalid and could not be restored.")
	if not instance_data.has("purchase_price") or (typeof(instance_data.get("purchase_price")) != TYPE_INT and typeof(instance_data.get("purchase_price")) != TYPE_FLOAT):
		# The original paid price cannot be reconstructed safely.
		instance_data["purchase_price"] = 0
		_append_recovery_warning(recovery_warnings, "Original purchase price could not be restored; sell refund is set to 0 Gold.")
	if not item_instances.has(instance_id) or not raw_data is Dictionary:
		_append_recovery_warning(recovery_warnings, "The saved item-instance record was missing or invalid.")
	instance_data["recovery_warnings"] = recovery_warnings
	item_instances[instance_id] = instance_data


func _create_recovered_instance() -> String:
	var instance_id := ""
	while instance_id == "" or item_instances.has(instance_id):
		instance_id = "item_instance_%d" % next_instance_id
		next_instance_id += 1
	item_instances[instance_id] = {
		"run_bonus_stats": {},
		"added_item_types": [],
		"purchase_price": 0,
		"recovery_warnings": [
			"Saved item-instance data was missing or duplicated. Run bonuses and added item types may be lost.",
			"Original purchase price could not be restored; sell refund is set to 0 Gold."
		]
	}
	return instance_id


func _append_recovery_warning(warnings: Array, warning: String) -> void:
	if not warnings.has(warning):
		warnings.append(warning)


func _clear_incompatible_shop_state() -> void:
	offers.clear()
	backpack.clear()
	siege = ["", "", "", "", "", "", "", "", ""]
	backpack_instance_ids.clear()
	siege_instance_ids = ["", "", "", "", "", "", "", "", ""]
	item_instances.clear()
	shop_frozen = false


func _item_display_name(item_id: String) -> String:
	var item: Dictionary = ItemCatalogue.get_item_by_id(item_id)
	if item.is_empty():
		return "UNKNOWN ITEM"
	return str(item["name"]) + "\n" + str(item["rarity"]).to_upper()


func _item_current_price(item_id: String) -> int:
	var item: Dictionary = ItemCatalogue.get_item_by_id(item_id)
	if item.is_empty():
		return 0
	var base_cost := int(item.get("cost", 0))
	return int(ceil(float(base_cost) * pow(1.03, max(0, shop_day - 1))))


func _build_screen() -> void:
	var background := TextureRect.new()
	background.texture = load("res://bg.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.055, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_layout := VBoxContainer.new()
	root_layout.add_theme_constant_override("separation", 8)
	margin.add_child(root_layout)

	var header := HBoxContainer.new()
	root_layout.add_child(header)

	var title := Label.new()
	title.text = "HOLO SIEGE  /  SHOP PHASE  •  " + _run_status_text()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 28)
	_apply_font(title)
	header.add_child(title)

	level_label = Label.new()
	level_label.add_theme_font_size_override("font_size", 20)
	_apply_font(level_label)
	header.add_child(level_label)

	var backpack_toggle := Button.new()
	backpack_toggle.text = "🎒 BACKPACK"
	backpack_toggle.custom_minimum_size = Vector2(170, 44)
	backpack_toggle.pressed.connect(_toggle_backpack)
	header.add_child(backpack_toggle)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 14)
	root_layout.add_child(columns)

	var siege_panel := _make_panel()
	siege_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	siege_panel.size_flags_stretch_ratio = 0.88
	columns.add_child(siege_panel)

	var siege_layout := VBoxContainer.new()
	siege_layout.add_theme_constant_override("separation", 8)
	siege_panel.add_child(siege_layout)

	var siege_title := Label.new()
	siege_title.text = "YOUR SIEGE  •  3 × 3"
	siege_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	siege_title.add_theme_font_size_override("font_size", 24)
	_apply_font(siege_title)
	siege_layout.add_child(siege_title)

	var board := GridContainer.new()
	board.columns = 3
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.add_theme_constant_override("h_separation", 8)
	board.add_theme_constant_override("v_separation", 8)
	siege_layout.add_child(board)

	for i in range(9):
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(0, 112)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.add_theme_font_size_override("font_size", 16)
		_apply_font(slot)
		slot.gui_input.connect(_on_item_control_gui_input.bind("siege", i))
		board.add_child(slot)
		siege_buttons.append(slot)

	var hp_title := Label.new()
	hp_title.text = "♥  SIEGE HP"
	hp_title.add_theme_font_size_override("font_size", 20)
	_apply_font(hp_title)
	siege_layout.add_child(hp_title)

	var hp_bar := ProgressBar.new()
	hp_bar.min_value = 0
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size.y = 18
	siege_layout.add_child(hp_bar)

	var hp_value := Label.new()
	hp_value.text = "100 / 100"
	hp_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_value.add_theme_font_size_override("font_size", 17)
	_apply_font(hp_value)
	siege_layout.add_child(hp_value)

	var shop_panel := _make_panel()
	shop_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_panel.size_flags_stretch_ratio = 1.12
	columns.add_child(shop_panel)

	var shop_layout := VBoxContainer.new()
	shop_layout.add_theme_constant_override("separation", 8)
	shop_panel.add_child(shop_layout)

	var shop_title := Label.new()
	shop_title.text = "ITEM SHOP  •  10 OFFERS"
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_title.add_theme_font_size_override("font_size", 24)
	_apply_font(shop_title)
	shop_layout.add_child(shop_title)

	var row_sizes := [4, 3, 3]
	var offer_index := 0
	for row_size in row_sizes:
		var offer_row := HBoxContainer.new()
		offer_row.alignment = BoxContainer.ALIGNMENT_CENTER
		offer_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		offer_row.add_theme_constant_override("separation", 7)
		shop_layout.add_child(offer_row)
		for j in range(row_size):
			var offer_button := Button.new()
			offer_button.custom_minimum_size = Vector2(0, 105)
			offer_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			offer_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
			offer_button.add_theme_font_size_override("font_size", 14)
			_apply_font(offer_button)
			offer_button.pressed.connect(_on_offer_pressed.bind(offer_index))
			offer_row.add_child(offer_button)
			offer_buttons.append(offer_button)
			offer_index += 1

	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 8)
	shop_layout.add_child(controls)

	var reroll_button := _make_action_button("↻ REROLL")
	reroll_button.pressed.connect(_on_reroll_pressed)
	controls.add_child(reroll_button)

	freeze_button = _make_action_button("❄ FREEZE")
	freeze_button.pressed.connect(_on_freeze_pressed)
	controls.add_child(freeze_button)

	var level_button := _make_action_button("LEVEL UP")
	level_button.pressed.connect(_on_level_up_pressed)
	controls.add_child(level_button)

	var exit_button := _make_action_button("EXIT SHOP → BATTLE")
	exit_button.custom_minimum_size.x = 230
	exit_button.pressed.connect(_on_exit_shop_pressed)
	shop_layout.add_child(exit_button)

	status_label = Label.new()
	status_label.text = "Catalogue shop. Income: %d gold on the next day. Reroll: %d gold." % [40 + (5 * player_level), _current_reroll_cost()]
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 15)
	_apply_font(status_label)
	root_layout.add_child(status_label)

	_build_backpack_popup()
	_build_detail_panel()
	_refresh_display()


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.075, 0.94)
	style.border_color = Color(0.30, 0.72, 0.88, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_action_button(label: String) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(130, 48)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 16)
	_apply_font(button)
	return button


func _build_backpack_popup() -> void:
	backpack_panel = Panel.new()
	backpack_panel.anchor_left = 0.44
	backpack_panel.anchor_top = 0.12
	backpack_panel.anchor_right = 0.99
	backpack_panel.anchor_bottom = 0.97
	backpack_panel.offset_left = 8
	backpack_panel.offset_top = 8
	backpack_panel.offset_right = -8
	backpack_panel.offset_bottom = -8
	backpack_panel.z_index = 20
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.035, 0.065, 0.99)
	style.border_color = Color(1.0, 0.78, 0.30, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	backpack_panel.add_theme_stylebox_override("panel", style)
	backpack_panel.visible = false
	add_child(backpack_panel)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 14
	layout.offset_top = 12
	layout.offset_right = -14
	layout.offset_bottom = -12
	backpack_panel.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var heading := Label.new()
	heading.text = "YOUR BACKPACK"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 24)
	_apply_font(heading)
	header.add_child(heading)

	var close_button := Button.new()
	close_button.text = "CLOSE ✕"
	close_button.pressed.connect(_toggle_backpack)
	header.add_child(close_button)

	var hint := Label.new()
	hint.text = "Tap an item for details. Hold for 1 second, then drag it between your Siege and backpack."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 14)
	_apply_font(hint)
	layout.add_child(hint)

	backpack_grid = GridContainer.new()
	backpack_grid.columns = 3
	backpack_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	backpack_grid.add_theme_constant_override("h_separation", 8)
	backpack_grid.add_theme_constant_override("v_separation", 8)
	layout.add_child(backpack_grid)


func _apply_font(control: Control) -> void:
	var font := load("res://CutePixel.ttf") as Font
	if font != null:
		control.add_theme_font_override("font", font)


func _toggle_backpack() -> void:
	backpack_open = not backpack_open
	backpack_panel.visible = backpack_open
	_refresh_display()


func _on_offer_pressed(index: int) -> void:
	if index >= offers.size() or offers[index] == "":
		return
	var item_id := offers[index]
	var price := _item_current_price(item_id)
	if starting_gold < price:
		status_label.text = "Not enough gold. %s costs %d gold; you have %d." % [
			_item_display_name(item_id).get_slice("\n", 0), price, starting_gold
		]
		return
	starting_gold -= price
	backpack.append(item_id)
	backpack_instance_ids.append(_create_item_instance(price))
	offers[index] = ""
	status_label.text = "Purchased %s for %d gold." % [
		_item_display_name(item_id).get_slice("\n", 0), price
	]
	_save_state()
	_refresh_display()


func _on_reroll_pressed() -> void:
	if shop_frozen:
		status_label.text = "Shop is frozen. Unfreeze it before rerolling."
		return
	var cost := _current_reroll_cost()
	if starting_gold < cost:
		status_label.text = "Not enough gold. Reroll costs %d gold." % cost
		return
	starting_gold -= cost
	rerolls_this_shop += 1
	_generate_offers()
	status_label.text = "Rerolled for %d gold. Next reroll: %d gold." % [cost, _current_reroll_cost()]
	_save_state()
	_refresh_display()


func _on_freeze_pressed() -> void:
	shop_frozen = not shop_frozen
	status_label.text = "Entire shop frozen." if shop_frozen else "Shop unfrozen."
	_save_state()
	_refresh_display()


func _on_level_up_pressed() -> void:
	var cost := int(ceil(float(_remaining_xp()) * GOLD_PER_XP))
	if starting_gold < cost:
		status_label.text = "Need %d gold to level up. You have %d." % [cost, starting_gold]
		return
	starting_gold -= cost
	current_xp = max(0, current_xp - _max_xp_for_level())
	player_level += 1
	status_label.text = "Level %d reached for %d gold." % [player_level, cost]
	_save_state()
	_refresh_display()


func _on_exit_shop_pressed() -> void:
	_save_state()
	get_tree().change_scene_to_file("res://battle_phase.tscn")


func _refresh_display() -> void:
	if not is_inside_tree():
		return
	if level_label != null:
		level_label.text = "DAY %d  •  LEVEL %d  •  XP %d/%d  •  GOLD %d" % [shop_day, player_level, current_xp, _max_xp_for_level(), starting_gold]
	if freeze_button != null:
		freeze_button.text = "❄ UNFREEZE" if shop_frozen else "❄ FREEZE"
	for i in range(offer_buttons.size()):
		var item_id := offers[i] if i < offers.size() else ""
		offer_buttons[i].text = (_item_display_name(item_id) + "\n" + str(_item_current_price(item_id)) + " GOLD") if item_id != "" else "SOLD / EMPTY"
		offer_buttons[i].disabled = item_id == ""
	for i in range(siege_buttons.size()):
		siege_buttons[i].text = _item_display_name(siege[i]) if siege[i] != "" else "EMPTY SLOT"
	for child in backpack_grid.get_children():
		child.queue_free()
	backpack_buttons.clear()
	for i in range(backpack.size()):
		var item_button := Button.new()
		item_button.text = _item_display_name(backpack[i])
		item_button.custom_minimum_size = Vector2(0, 66)
		item_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_button.add_theme_font_size_override("font_size", 15)
		_apply_font(item_button)
		item_button.gui_input.connect(_on_item_control_gui_input.bind("backpack", i))
		backpack_grid.add_child(item_button)
		backpack_buttons.append(item_button)
	if backpack.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Backpack is empty. Buy an item from the shop."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		backpack_grid.add_child(empty_label)
	_refresh_detail_panel()


func _create_item_instance(purchase_price: int) -> String:
	var instance_id := "item_instance_%d" % next_instance_id
	next_instance_id += 1
	item_instances[instance_id] = {
		"run_bonus_stats": {},
		"added_item_types": [],
		"purchase_price": purchase_price
	}
	return instance_id



func _process(delta: float) -> void:
	if press_active and not drag_active:
		press_elapsed += delta
		if press_elapsed >= 1.0:
			_start_item_drag()
	if drag_active and is_instance_valid(drag_preview):
		drag_preview.global_position = pointer_position + Vector2(14, 14)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		pointer_position = event.position
		if event.pressed:
			if not _point_over_item_control(pointer_position) and not _point_over_detail_panel(pointer_position):
				_close_detail_panel()
		elif press_active:
			_finish_item_press()
	elif event is InputEventScreenDrag:
		pointer_position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer_position = event.position
		if event.pressed:
			if not _point_over_item_control(pointer_position) and not _point_over_detail_panel(pointer_position):
				_close_detail_panel()
		elif press_active:
			_finish_item_press()
	elif event is InputEventMouseMotion:
		pointer_position = event.position


func _on_item_control_gui_input(event: InputEvent, kind: String, index: int) -> void:
	var pressed := false
	if event is InputEventScreenTouch:
		pressed = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
	if pressed:
		_begin_item_press(kind, index)
		accept_event()


func _begin_item_press(kind: String, index: int) -> void:
	var item_id := ""
	var instance_id := ""
	if kind == "siege":
		if index < 0 or index >= siege.size(): return
		item_id = siege[index]
		instance_id = siege_instance_ids[index]
	elif kind == "backpack":
		if index < 0 or index >= backpack.size(): return
		item_id = backpack[index]
		instance_id = backpack_instance_ids[index]
	if item_id == "":
		_close_detail_panel()
		return
	press_active = true
	press_elapsed = 0.0
	press_source_kind = kind
	press_source_index = index
	press_source_item_id = item_id
	press_source_instance_id = instance_id
	drag_active = false


func _start_item_drag() -> void:
	if not press_active or press_source_item_id == "":
		return
	drag_active = true
	_close_detail_panel()
	drag_preview = Label.new()
	drag_preview.text = _item_display_name(press_source_item_id).get_slice("\n", 0)
	drag_preview.add_theme_font_size_override("font_size", 16)
	_apply_font(drag_preview)
	drag_preview.z_index = 100
	drag_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(drag_preview)
	drag_preview.global_position = pointer_position + Vector2(14, 14)


func _finish_item_press() -> void:
	if not press_active: return
	if drag_active:
		_perform_item_drop(pointer_position)
	else:
		_open_item_details(press_source_kind, press_source_index)
	press_active = false
	press_elapsed = 0.0
	drag_active = false
	press_source_kind = ""
	press_source_index = -1
	press_source_item_id = ""
	press_source_instance_id = ""
	if is_instance_valid(drag_preview):
		drag_preview.queue_free()
	drag_preview = null


func _point_over_item_control(point: Vector2) -> bool:
	for control in siege_buttons:
		if control.get_global_rect().has_point(point): return true
	if backpack_open:
		for control in backpack_buttons:
			if is_instance_valid(control) and control.get_global_rect().has_point(point): return true
	return false


func _point_over_detail_panel(point: Vector2) -> bool:
	return detail_panel != null and detail_panel.visible and detail_panel.get_global_rect().has_point(point)


func _find_item_drop_target(point: Vector2) -> Dictionary:
	for i in range(siege_buttons.size()):
		if siege_buttons[i].get_global_rect().has_point(point):
			return {"kind": "siege", "index": i}
	if backpack_open:
		for i in range(backpack_buttons.size()):
			if is_instance_valid(backpack_buttons[i]) and backpack_buttons[i].get_global_rect().has_point(point):
				return {"kind": "backpack", "index": i}
	if backpack_panel != null and backpack_panel.visible and backpack_panel.get_global_rect().has_point(point):
		return {"kind": "backpack_area", "index": -1}
	return {}


func _perform_item_drop(point: Vector2) -> void:
	var target := _find_item_drop_target(point)
	if target.is_empty(): return
	var is_consumable := bool(ItemCatalogue.get_item_by_id(press_source_item_id).get("is_consumable", false))
	if is_consumable:
		if target["kind"] == "backpack_area": return
		var target_id := _get_item_at(str(target["kind"]), int(target["index"]))
		if target_id == "" or bool(ItemCatalogue.get_item_by_id(target_id).get("is_consumable", false)):
			status_label.text = "That is not a valid consumable target."
			return
		_show_consumable_confirmation(press_source_instance_id, _get_instance_at(str(target["kind"]), int(target["index"])))
		return
	_move_normal_item(str(target["kind"]), int(target["index"]))


func _get_item_at(kind: String, index: int) -> String:
	if kind == "siege" and index >= 0 and index < siege.size(): return siege[index]
	if kind == "backpack" and index >= 0 and index < backpack.size(): return backpack[index]
	return ""


func _get_instance_at(kind: String, index: int) -> String:
	if kind == "siege" and index >= 0 and index < siege_instance_ids.size(): return siege_instance_ids[index]
	if kind == "backpack" and index >= 0 and index < backpack_instance_ids.size(): return backpack_instance_ids[index]
	return ""


func _move_normal_item(target_kind: String, target_index: int) -> void:
	if press_source_kind == "backpack":
		var source_backpack_index := press_source_index
		if source_backpack_index < 0 or source_backpack_index >= backpack.size(): return
		if target_kind == "siege":
			var old_item := siege[target_index]
			var old_instance := siege_instance_ids[target_index]
			siege[target_index] = backpack[source_backpack_index]
			siege_instance_ids[target_index] = backpack_instance_ids[source_backpack_index]
			if old_item == "":
				backpack.remove_at(source_backpack_index)
				backpack_instance_ids.remove_at(source_backpack_index)
			else:
				backpack[source_backpack_index] = old_item
				backpack_instance_ids[source_backpack_index] = old_instance
		elif target_kind == "backpack" and target_index >= 0 and target_index < backpack.size():
			var swap_item_backpack := backpack[target_index]
			var swap_instance_backpack := backpack_instance_ids[target_index]
			backpack[target_index] = backpack[source_backpack_index]
			backpack_instance_ids[target_index] = backpack_instance_ids[source_backpack_index]
			backpack[source_backpack_index] = swap_item_backpack
			backpack_instance_ids[source_backpack_index] = swap_instance_backpack
	elif press_source_kind == "siege":
		var source_siege_index := press_source_index
		if source_siege_index < 0 or source_siege_index >= siege.size(): return
		if target_kind == "siege":
			var swap_item_siege := siege[target_index]
			var swap_instance_siege := siege_instance_ids[target_index]
			siege[target_index] = siege[source_siege_index]
			siege_instance_ids[target_index] = siege_instance_ids[source_siege_index]
			siege[source_siege_index] = swap_item_siege
			siege_instance_ids[source_siege_index] = swap_instance_siege
		elif target_kind == "backpack":
			var swap_item_to_backpack := backpack[target_index]
			var swap_instance_to_backpack := backpack_instance_ids[target_index]
			backpack[target_index] = siege[source_siege_index]
			backpack_instance_ids[target_index] = siege_instance_ids[source_siege_index]
			siege[source_siege_index] = swap_item_to_backpack
			siege_instance_ids[source_siege_index] = swap_instance_to_backpack
		elif target_kind == "backpack_area":
			backpack.append(siege[source_siege_index])
			backpack_instance_ids.append(siege_instance_ids[source_siege_index])
			siege[source_siege_index] = ""
			siege_instance_ids[source_siege_index] = ""
	status_label.text = "Item moved."
	_save_state()
	_refresh_display()


func _show_consumable_confirmation(consumable_instance_id: String, target_instance_id: String) -> void:
	var consumable_id := _find_item_id_by_instance(consumable_instance_id)
	var target_id := _find_item_id_by_instance(target_instance_id)
	if consumable_id == "" or target_id == "": return
	var consumable: Dictionary = ItemCatalogue.get_item_by_id(consumable_id)
	var ability: Dictionary = consumable.get("ability", {})
	var target: Dictionary = ItemCatalogue.get_item_by_id(target_id)
	var dialog := ConfirmationDialog.new()
	dialog.title = "Use Consumable?"
	dialog.dialog_text = "%s\nEffect: %s\n\nAre you sure you want to use it on %s?" % [
		str(consumable.get("name", consumable_id)), _consumable_effect_text(ability), str(target.get("name", target_id))
	]
	dialog.ok_button_text = "Yes"
	dialog.cancel_button_text = "No"
	dialog.confirmed.connect(_confirm_consumable_use.bind(consumable_instance_id, target_instance_id))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(520, 300))


func _consumable_effect_text(ability: Dictionary) -> String:
	var effects: Array = []
	for stat in ["damage", "burn", "bleed", "poison", "shock", "heal", "block", "crit", "lifesteal"]:
		if ability.has(stat): effects.append("%s +%s" % [stat.capitalize(), str(ability[stat])])
	return _join_text(effects, ", ") if not effects.is_empty() else "No supported effect"


func _confirm_consumable_use(consumable_instance_id: String, target_instance_id: String) -> void:
	var consumable_id := _find_item_id_by_instance(consumable_instance_id)
	var target_id := _find_item_id_by_instance(target_instance_id)
	if consumable_id == "" or target_id == "": return
	var consumable: Dictionary = ItemCatalogue.get_item_by_id(consumable_id)
	var ability: Dictionary = consumable.get("ability", {})
	if str(ability.get("effect_type", "")) != "consumable_add_stats":
		status_label.text = "This consumable effect is not supported yet."
		return
	var target_data: Dictionary = item_instances.get(target_instance_id, {"run_bonus_stats": {}, "added_item_types": []})
	var bonuses: Dictionary = target_data.get("run_bonus_stats", {})
	var applied := false
	for stat in ["damage", "burn", "bleed", "poison", "shock", "heal", "block", "crit", "lifesteal"]:
		if ability.has(stat):
			bonuses[stat] = float(bonuses.get(stat, 0.0)) + float(ability[stat])
			applied = true
	if not applied:
		status_label.text = "No effect was applied; the consumable was kept."
		return
	target_data["run_bonus_stats"] = bonuses
	item_instances[target_instance_id] = target_data
	_remove_backpack_instance(consumable_instance_id)
	status_label.text = str(consumable.get("name", consumable_id)) + " used successfully."
	_save_state()
	_refresh_display()


func _remove_backpack_instance(instance_id: String) -> void:
	for i in range(backpack_instance_ids.size()):
		if backpack_instance_ids[i] == instance_id:
			backpack_instance_ids.remove_at(i)
			backpack.remove_at(i)
			item_instances.erase(instance_id)
			return


func _find_item_id_by_instance(instance_id: String) -> String:
	for i in range(backpack_instance_ids.size()):
		if backpack_instance_ids[i] == instance_id: return backpack[i]
	for i in range(siege_instance_ids.size()):
		if siege_instance_ids[i] == instance_id: return siege[i]
	return ""


func _build_detail_panel() -> void:
	detail_panel = Panel.new()
	detail_panel.anchor_left = 0.54
	detail_panel.anchor_top = 0.68
	detail_panel.anchor_right = 0.985
	detail_panel.anchor_bottom = 0.98
	detail_panel.z_index = 30
	detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	detail_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.012, 0.025, 0.05, 0.98)
	style.border_color = Color(0.45, 0.82, 1.0, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	detail_panel.add_theme_stylebox_override("panel", style)
	add_child(detail_panel)
	var detail_layout := VBoxContainer.new()
	detail_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_layout.offset_left = 10
	detail_layout.offset_top = 8
	detail_layout.offset_right = -10
	detail_layout.offset_bottom = -8
	detail_layout.add_theme_constant_override("separation", 6)
	detail_panel.add_child(detail_layout)

	detail_label = Label.new()
	detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.add_theme_font_size_override("font_size", 14)
	_apply_font(detail_label)
	detail_layout.add_child(detail_label)

	sell_button = Button.new()
	sell_button.text = "SELL"
	sell_button.custom_minimum_size.y = 38
	sell_button.add_theme_font_size_override("font_size", 15)
	_apply_font(sell_button)
	sell_button.pressed.connect(_show_sell_confirmation)
	detail_layout.add_child(sell_button)


func _open_item_details(kind: String, index: int) -> void:
	var item_id := _get_item_at(kind, index)
	var instance_id := _get_instance_at(kind, index)
	if item_id == "" or instance_id == "":
		_close_detail_panel()
		return
	detail_instance_id = instance_id
	detail_panel.visible = true
	_refresh_detail_panel()


func _refresh_detail_panel() -> void:
	if detail_panel == null or not detail_panel.visible or detail_instance_id == "": return
	var item_id := _find_item_id_by_instance(detail_instance_id)
	if item_id == "":
		_close_detail_panel()
		return
	var definition: Dictionary = ItemCatalogue.get_item_by_id(item_id)
	var instance: Dictionary = item_instances.get(detail_instance_id, {})
	var stats: Dictionary = definition.get("stats", {}).duplicate(true)
	var bonuses: Dictionary = instance.get("run_bonus_stats", {})
	for stat in bonuses:
		stats[stat] = float(stats.get(stat, 0.0)) + float(bonuses[stat])
	var lines: Array = [
		str(definition.get("name", item_id)),
		"Unit Tag: " + str(definition.get("unit_tag", "Unknown")),
		"Item Type(s): " + _join_text(definition.get("item_types", []), ", "),
		"Rarity: " + str(definition.get("rarity", "Unknown"))
	]
	var keys: Array = stats.keys()
	keys.sort()
	for stat in keys:
		if float(stats[stat]) != 0.0: lines.append("%s: %s" % [str(stat).capitalize(), str(stats[stat])])
	if not bonuses.is_empty(): lines.append("Run bonuses are included in the totals above.")
	var recovery_warnings: Variant = instance.get("recovery_warnings", [])
	if recovery_warnings is Array and not recovery_warnings.is_empty():
		lines.append("RECOVERY WARNING:")
		for warning in recovery_warnings:
			lines.append("• " + str(warning))
	detail_label.text = _join_text(lines, "\n")
	if sell_button != null:
		var purchase_price := int(instance["purchase_price"])
		var refund := int(ceil(float(purchase_price) * 0.60))
		sell_button.text = "SELL FOR %d GOLD" % refund
		sell_button.visible = true


func _show_sell_confirmation() -> void:
	if detail_instance_id == "":
		return
	var item_id := _find_item_id_by_instance(detail_instance_id)
	if item_id == "":
		_close_detail_panel()
		return
	var instance: Dictionary = item_instances.get(detail_instance_id, {})
	var purchase_price := int(instance["purchase_price"])
	var refund := int(ceil(float(purchase_price) * 0.60))
	var definition: Dictionary = ItemCatalogue.get_item_by_id(item_id)
	var dialog := ConfirmationDialog.new()
	dialog.title = "Sell Item?"
	dialog.dialog_text = "Sell %s for %d Gold?" % [str(definition.get("name", item_id)), refund]
	dialog.ok_button_text = "Yes"
	dialog.cancel_button_text = "No"
	dialog.confirmed.connect(_sell_item_instance.bind(detail_instance_id))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(440, 220))


func _sell_item_instance(instance_id: String) -> void:
	var item_id := _find_item_id_by_instance(instance_id)
	if item_id == "":
		return
	var instance: Dictionary = item_instances.get(instance_id, {})
	var purchase_price := int(instance["purchase_price"])
	var refund := int(ceil(float(purchase_price) * 0.60))
	var definition: Dictionary = ItemCatalogue.get_item_by_id(item_id)
	var item_name := str(definition.get("name", item_id))

	# Remove the sold item from whichever inventory currently owns it.
	for i in range(backpack_instance_ids.size() - 1, -1, -1):
		if backpack_instance_ids[i] == instance_id:
			backpack_instance_ids.remove_at(i)
			backpack.remove_at(i)
			break
	for i in range(siege_instance_ids.size()):
		if siege_instance_ids[i] == instance_id:
			siege_instance_ids[i] = ""
			siege[i] = ""
			break

	# Bonuses live on recipient instances: donor sale does not remove them.
	# Selling a recipient erases that instance and its attached bonuses.
	item_instances.erase(instance_id)
	starting_gold += refund
	_close_detail_panel()
	status_label.text = "Sold %s for %d Gold." % [item_name, refund]
	_save_state()
	_refresh_display()


func _close_detail_panel() -> void:
	if detail_panel != null: detail_panel.visible = false
	detail_instance_id = ""


func _join_text(values: Array, delimiter: String) -> String:
	var result := ""
	for value in values:
		if result != "":
			result += delimiter
		result += str(value)
	return result
