extends Control

var status_label: Label

func _ready() -> void:
	_build_menu()


func _build_menu() -> void:
	var background := TextureRect.new()
	background.texture = load("res://bg.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var panel := Panel.new()
	panel.anchor_left = 0.18
	panel.anchor_top = 0.69
	panel.anchor_right = 0.82
	panel.anchor_bottom = 0.97
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.055, 0.09, 0.78)
	panel_style.border_color = Color(0.10, 0.88, 0.95, 0.75)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 14
	layout.offset_top = 10
	layout.offset_right = -14
	layout.offset_bottom = -8
	layout.add_theme_constant_override("separation", 4)
	panel.add_child(layout)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buttons.add_theme_constant_override("separation", 24)
	layout.add_child(buttons)

	var start_button := _make_image_button("res://start.jpg")
	buttons.add_child(start_button)
	start_button.pressed.connect(_on_start_pressed)

	var quit_button := _make_image_button("res://quit.jpg")
	buttons.add_child(quit_button)
	quit_button.pressed.connect(_on_quit_pressed)

	status_label = Label.new()
	status_label.text = " "
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color(0.78, 0.94, 1.0))
	status_label.add_theme_font_size_override("font_size", 16)
	layout.add_child(status_label)


func _make_image_button(image_path: String) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = load(image_path)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = Vector2(230, 94)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func _on_start_pressed() -> void:
	_reset_run_state()
	get_tree().change_scene_to_file("res://tag_selection.tscn")


func _reset_run_state() -> void:
	var root := get_tree().root
	var run_meta_keys := [
		"holo_siege_selected_unit_tags",
		"holo_siege_selected_trait_candidates",
		"holo_siege_active_trait_ids",
		"holo_siege_active_traits",
		"holo_siege_shop_offers",
		"holo_siege_backpack",
		"holo_siege_board",
		"holo_siege_shop_frozen",
		"holo_siege_player_level",
		"holo_siege_gold",
		"holo_siege_current_xp",
		"holo_siege_shop_day",
		"holo_siege_rerolls_this_shop",
		"holo_siege_backpack_instance_ids",
		"holo_siege_board_instance_ids",
		"holo_siege_item_instances",
		"holo_siege_next_instance_id",
		"holo_siege_battle_return_pending",
		"holo_siege_last_battle_winner",
		"holo_siege_battle_gold_gained",
		"holo_siege_battle_permanent_bonuses",
		"holo_siege_player_max_hp",
		"holo_siege_run_mode",
		"holo_siege_ranked_wins",
		"holo_siege_run_lives",
		"holo_siege_run_ended",
		"holo_siege_ranked_result_pending"
	]
	for meta_key in run_meta_keys:
		if root.has_meta(meta_key):
			root.remove_meta(meta_key)

	# Every new run begins in Ranked with five shared lives.
	root.set_meta("holo_siege_player_max_hp", 800.0)
	root.set_meta("holo_siege_run_mode", "RANKED")
	root.set_meta("holo_siege_ranked_wins", 0)
	root.set_meta("holo_siege_run_lives", 5)
	root.set_meta("holo_siege_run_ended", false)
	root.set_meta("holo_siege_ranked_result_pending", "")


func _on_quit_pressed() -> void:
	get_tree().quit()
