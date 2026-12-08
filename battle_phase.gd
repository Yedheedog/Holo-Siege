extends Control

const CombatEngine = preload("res://combat_engine.gd")
const ItemCatalogue = preload("res://item_catalogue.gd")

var engine = CombatEngine.new()
var timer_label: Label
var status_label: Label
var player_hp_bar: ProgressBar
var enemy_hp_bar: ProgressBar
var player_summary: Label
var enemy_summary: Label
var player_slots: Array[Label] = []
var enemy_slots: Array[Label] = []
var return_button: Button
var refresh_accumulator := 0.0


func _ready() -> void:
	var root := get_tree().root
	var player_board: Array = root.get_meta("holo_siege_board", ["", "", "", "", "", "", "", "", ""])
	var player_instance_ids: Array = root.get_meta("holo_siege_board_instance_ids", ["", "", "", "", "", "", "", "", ""])
	var item_instance_data: Dictionary = root.get_meta("holo_siege_item_instances", {})
	var player_max_hp := float(root.get_meta("holo_siege_player_max_hp", 800.0))
	engine.start_battle(player_board, player_instance_ids, item_instance_data, player_max_hp)
	_build_screen()
	_refresh_screen()


func _process(delta: float) -> void:
	if engine.finished:
		return
	engine.advance(delta)
	refresh_accumulator += delta
	if refresh_accumulator >= 0.1 or engine.finished:
		refresh_accumulator = 0.0
		_refresh_screen()


func _build_screen() -> void:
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

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var title := Label.new()
	title.text = "HOLO SIEGE  /  BATTLE  •  " + _run_status_text()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 25)
	_apply_font(title)
	header.add_child(title)

	timer_label = Label.new()
	timer_label.add_theme_font_size_override("font_size", 24)
	_apply_font(timer_label)
	header.add_child(timer_label)

	var towers_row := HBoxContainer.new()
	towers_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	towers_row.add_theme_constant_override("separation", 14)
	layout.add_child(towers_row)

	var player_panel := _make_panel()
	player_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	towers_row.add_child(player_panel)
	var player_layout := VBoxContainer.new()
	player_panel.add_child(player_layout)

	var player_title := Label.new()
	player_title.text = "YOUR SIEGE"
	player_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_title.add_theme_font_size_override("font_size", 22)
	_apply_font(player_title)
	player_layout.add_child(player_title)

	player_hp_bar = ProgressBar.new()
	player_hp_bar.max_value = 150
	player_hp_bar.show_percentage = false
	player_hp_bar.custom_minimum_size.y = 20
	player_layout.add_child(player_hp_bar)

	player_summary = Label.new()
	player_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_summary.add_theme_font_size_override("font_size", 15)
	_apply_font(player_summary)
	player_layout.add_child(player_summary)

	var player_grid := GridContainer.new()
	player_grid.columns = 3
	player_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	player_grid.add_theme_constant_override("h_separation", 5)
	player_grid.add_theme_constant_override("v_separation", 5)
	player_layout.add_child(player_grid)
	for i in range(9):
		var slot := Label.new()
		slot.custom_minimum_size = Vector2(0, 62)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_theme_font_size_override("font_size", 12)
		_apply_font(slot)
		slot.add_theme_color_override("font_color", Color(0.85, 0.94, 1.0))
		slot.add_theme_stylebox_override("normal", _slot_style())
		player_grid.add_child(slot)
		player_slots.append(slot)

	var enemy_panel := _make_panel()
	enemy_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	towers_row.add_child(enemy_panel)
	var enemy_layout := VBoxContainer.new()
	enemy_panel.add_child(enemy_layout)

	var enemy_title := Label.new()
	enemy_title.text = "RANDOM ENEMY SIEGE"
	enemy_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_title.add_theme_font_size_override("font_size", 22)
	_apply_font(enemy_title)
	enemy_layout.add_child(enemy_title)

	enemy_hp_bar = ProgressBar.new()
	enemy_hp_bar.max_value = 150
	enemy_hp_bar.show_percentage = false
	enemy_hp_bar.custom_minimum_size.y = 20
	enemy_layout.add_child(enemy_hp_bar)

	enemy_summary = Label.new()
	enemy_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_summary.add_theme_font_size_override("font_size", 15)
	_apply_font(enemy_summary)
	enemy_layout.add_child(enemy_summary)

	var enemy_grid := GridContainer.new()
	enemy_grid.columns = 3
	enemy_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	enemy_grid.add_theme_constant_override("h_separation", 5)
	enemy_grid.add_theme_constant_override("v_separation", 5)
	enemy_layout.add_child(enemy_grid)
	for i in range(9):
		var slot := Label.new()
		slot.custom_minimum_size = Vector2(0, 62)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_theme_font_size_override("font_size", 12)
		_apply_font(slot)
		slot.add_theme_color_override("font_color", Color(1.0, 0.86, 0.86))
		slot.add_theme_stylebox_override("normal", _slot_style())
		enemy_grid.add_child(slot)
		enemy_slots.append(slot)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 17)
	_apply_font(status_label)
	layout.add_child(status_label)

	return_button = Button.new()
	return_button.text = "RETURN TO SHOP"
	return_button.custom_minimum_size = Vector2(240, 48)
	return_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return_button.add_theme_font_size_override("font_size", 17)
	_apply_font(return_button)
	return_button.pressed.connect(_return_to_shop)
	return_button.visible = false
	layout.add_child(return_button)


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.075, 0.94)
	style.border_color = Color(0.30, 0.72, 0.88, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _slot_style() -> StyleBox:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.13, 0.96)
	style.border_color = Color(0.22, 0.42, 0.58, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style


func _apply_font(control: Control) -> void:
	var font := load("res://CutePixel.ttf") as Font
	if font != null:
		control.add_theme_font_override("font", font)


func _refresh_screen() -> void:
	timer_label.text = engine.get_time_text()
	var player: Dictionary = engine.get_tower_summary(0)
	var enemy: Dictionary = engine.get_tower_summary(1)
	if player.is_empty() or enemy.is_empty():
		return

	player_hp_bar.max_value = float(player["max_hp"]) * 1.5
	player_hp_bar.value = float(player["hp"])
	enemy_hp_bar.max_value = float(enemy["max_hp"]) * 1.5
	enemy_hp_bar.value = float(enemy["hp"])
	player_summary.text = _tower_stats_text(player)
	enemy_summary.text = _tower_stats_text(enemy)

	for i in range(9):
		player_slots[i].text = _item_text(player["items"][i])
		enemy_slots[i].text = _item_text(enemy["items"][i])

	status_label.text = engine.get_battle_status()
	return_button.visible = engine.finished


func _run_status_text() -> String:
	var root := get_tree().root
	var mode := str(root.get_meta("holo_siege_run_mode", "RANKED"))
	var wins := int(root.get_meta("holo_siege_ranked_wins", 0))
	var lives := int(root.get_meta("holo_siege_run_lives", 5))
	if mode == "RANKED":
		return "RANKED  •  WINS %d/10  •  LIVES %d/5" % [wins, lives]
	return "ENDLESS  •  RANKED WINS %d  •  LIVES %d/5" % [wins, lives]


func _tower_stats_text(tower: Dictionary) -> String:
	var ailments: Dictionary = tower["ailments"]
	var ailment_text := "P %d  B %d  BL %d  SH %d" % [
		int(ailments["poison"]), int(ailments["burn"]),
		int(ailments["bleed"]), int(ailments["shock"])
	]
	return "HP %.0f / %.0f     Block %.0f\n%s" % [
		float(tower["hp"]), float(tower["max_hp"]), float(tower["block"]), ailment_text
	]


func _item_text(item: Dictionary) -> String:
	if item.is_empty():
		return "EMPTY"
	var stats: Dictionary = item["stats"]
	var cooldown := float(stats.get("cooldown", 1.0))
	return "%s\nCD %.1fs" % [str(item["name"]), cooldown]


func _return_to_shop() -> void:
	var root := get_tree().root
	var player_tower: Dictionary = engine.get_tower_summary(0)
	var permanent_bonuses: Dictionary = {}
	for item_value in player_tower.get("items", []):
		var item: Dictionary = item_value
		var instance_id := str(item.get("instance_id", ""))
		var item_bonuses: Dictionary = item.get("permanent_bonus_stats", {})
		if instance_id != "" and not item_bonuses.is_empty():
			permanent_bonuses[instance_id] = item_bonuses.duplicate(true)

	root.set_meta("holo_siege_battle_return_pending", true)
	root.set_meta("holo_siege_last_battle_winner", engine.winner)
	root.set_meta("holo_siege_battle_gold_gained", int(player_tower.get("gold_gained", 0)))
	root.set_meta("holo_siege_battle_permanent_bonuses", permanent_bonuses)
	root.set_meta("holo_siege_player_max_hp", float(player_tower.get("max_hp", 800.0)))
	get_tree().change_scene_to_file("res://shop_phase.tscn")
