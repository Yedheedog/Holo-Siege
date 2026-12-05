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
var selected_backpack_index := -1

var offer_buttons: Array[Button] = []
var siege_buttons: Array[Button] = []
var backpack_buttons: Array[Button] = []
var status_label: Label
var freeze_button: Button
var level_label: Label
var backpack_panel: Panel
var backpack_grid: GridContainer

func _ready() -> void:
	randomize()
	_load_saved_state()
	_sanitize_saved_items()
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
	_process_battle_return()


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


func _process_battle_return() -> void:
	var root := get_tree().root
	if not bool(root.get_meta("holo_siege_battle_return_pending", false)):
		return
	root.set_meta("holo_siege_battle_return_pending", false)
	var last_winner := str(root.get_meta("holo_siege_last_battle_winner", ""))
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
	_save_state()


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
	# Older shop sessions stored display names instead of catalogue IDs.
	# Clear that incompatible temporary state rather than showing invalid items.
	for item_id in offers:
		if ItemCatalogue.get_item_by_id(item_id).is_empty():
			_clear_incompatible_shop_state()
			return
	for item_id in backpack:
		if ItemCatalogue.get_item_by_id(item_id).is_empty():
			_clear_incompatible_shop_state()
			return
	for item_id in siege:
		if item_id != "" and ItemCatalogue.get_item_by_id(item_id).is_empty():
			_clear_incompatible_shop_state()
			return


func _clear_incompatible_shop_state() -> void:
	offers.clear()
	backpack.clear()
	siege = ["", "", "", "", "", "", "", "", ""]
	shop_frozen = false
	selected_backpack_index = -1


func _item_display_name(item_id: String) -> String:
	var item: Dictionary = ItemCatalogue.get_item_by_id(item_id)
	if item.is_empty():
		return "UNKNOWN ITEM"
	return str(item["name"]) + "\n" + str(item["rarity"]).to_upper()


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
	title.text = "HOLO SIEGE  /  SHOP PHASE"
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
		slot.pressed.connect(_on_siege_slot_pressed.bind(i))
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
	hint.text = "Select an item, then tap a Siege slot. Tap an occupied Siege slot to return it here."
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
	selected_backpack_index = -1
	_refresh_display()


func _on_offer_pressed(index: int) -> void:
	if index >= offers.size() or offers[index] == "":
		return
	backpack.append(offers[index])
	var item_name := _item_display_name(backpack.back()).get_slice("\n", 0)
	offers[index] = ""
	status_label.text = "Added to backpack: " + item_name
	_save_state()
	_refresh_display()


func _on_backpack_item_pressed(index: int) -> void:
	selected_backpack_index = index
	status_label.text = "Selected " + _item_display_name(backpack[index]).get_slice("\n", 0) + ". Now tap a Siege slot."
	_refresh_display()


func _on_siege_slot_pressed(index: int) -> void:
	if not backpack_open:
		return
	if selected_backpack_index >= 0 and selected_backpack_index < backpack.size():
		var chosen: String = backpack[selected_backpack_index]
		if siege[index] == "":
			siege[index] = chosen
			backpack.remove_at(selected_backpack_index)
		else:
			var displaced: String = siege[index]
			siege[index] = chosen
			backpack[selected_backpack_index] = displaced
		selected_backpack_index = -1
		status_label.text = "Siege arrangement updated."
	elif siege[index] != "":
		backpack.append(siege[index])
		status_label.text = "Returned " + _item_display_name(siege[index]).get_slice("\n", 0) + " to backpack."
		siege[index] = ""
	else:
		status_label.text = "Choose a backpack item first."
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
		offer_buttons[i].text = _item_display_name(item_id) if item_id != "" else "SOLD / EMPTY"
		offer_buttons[i].disabled = item_id == ""
	for i in range(siege_buttons.size()):
		siege_buttons[i].text = _item_display_name(siege[i]) if siege[i] != "" else "EMPTY SLOT"
	for child in backpack_grid.get_children():
		child.queue_free()
	backpack_buttons.clear()
	for i in range(backpack.size()):
		var item_button := Button.new()
		item_button.text = _item_display_name(backpack[i])
		if i == selected_backpack_index:
			item_button.text += "\nSELECTED"
		item_button.custom_minimum_size = Vector2(0, 66)
		item_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_button.add_theme_font_size_override("font_size", 15)
		_apply_font(item_button)
		item_button.pressed.connect(_on_backpack_item_pressed.bind(i))
		backpack_grid.add_child(item_button)
		backpack_buttons.append(item_button)
	if backpack.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Backpack is empty. Buy an item from the shop."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		backpack_grid.add_child(empty_label)
