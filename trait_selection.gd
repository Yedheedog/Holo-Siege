extends Control

const TraitCatalogue = preload("res://trait_catalogue.gd")
const CANDIDATE_COUNT := 15
const WINNING_SLOTS := 3

var selected_traits: Array[int] = []
var trait_buttons: Array[Button] = []
var reel_labels: Array[Label] = []
var count_label: Label
var status_label: Label
var confirm_button: Button
var pixel_font: Font
var choice_locked := false


func _ready() -> void:
	pixel_font = load("res://CutePixel.ttf") as Font
	_build_screen()


func _build_screen() -> void:
	var background := TextureRect.new()
	background.texture = load("res://bg.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.055, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	margin.add_child(layout)

	var heading := Label.new()
	heading.text = "TRAIT SLOT MACHINE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	_apply_font(heading)
	layout.add_child(heading)

	var instruction := Label.new()
	instruction.text = "Choose 15 candidates. The machine will roll 3 winning slots!"
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 17)
	_apply_font(instruction)
	layout.add_child(instruction)

	var traits_grid := GridContainer.new()
	traits_grid.columns = 5
	traits_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	traits_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	traits_grid.add_theme_constant_override("h_separation", 9)
	traits_grid.add_theme_constant_override("v_separation", 6)
	layout.add_child(traits_grid)

	for i in range(TraitCatalogue.TRAITS.size()):
		traits_grid.add_child(_make_trait_button(i))

	var machine_panel := PanelContainer.new()
	machine_panel.add_theme_stylebox_override("panel", _trait_style(Color(0.015, 0.025, 0.055, 0.94), Color(0.95, 0.72, 0.25, 0.95)))
	layout.add_child(machine_panel)

	var machine_layout := VBoxContainer.new()
	machine_layout.add_theme_constant_override("separation", 3)
	machine_panel.add_child(machine_layout)

	var machine_title := Label.new()
	machine_title.text = "WINNING CENTER ROW"
	machine_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	machine_title.add_theme_font_size_override("font_size", 17)
	_apply_font(machine_title)
	machine_layout.add_child(machine_title)

	var reels := HBoxContainer.new()
	reels.alignment = BoxContainer.ALIGNMENT_CENTER
	reels.add_theme_constant_override("separation", 12)
	machine_layout.add_child(reels)

	for i in range(WINNING_SLOTS):
		var reel := Label.new()
		reel.text = " ? "
		reel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		reel.custom_minimum_size = Vector2(220, 48)
		reel.add_theme_font_size_override("font_size", 20)
		reel.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
		reel.add_theme_stylebox_override("normal", _trait_style(Color(0.10, 0.12, 0.18, 1.0), Color(0.95, 0.72, 0.25, 1.0)))
		_apply_font(reel)
		reels.add_child(reel)
		reel_labels.append(reel)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	layout.add_child(footer)

	count_label = Label.new()
	count_label.add_theme_font_size_override("font_size", 19)
	_apply_font(count_label)
	footer.add_child(count_label)

	status_label = Label.new()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 16)
	_apply_font(status_label)
	footer.add_child(status_label)

	confirm_button = Button.new()
	confirm_button.text = "SPIN THE MACHINE"
	confirm_button.custom_minimum_size = Vector2(230, 48)
	confirm_button.disabled = true
	confirm_button.add_theme_font_size_override("font_size", 17)
	_apply_font(confirm_button)
	confirm_button.pressed.connect(_on_confirm_pressed)
	footer.add_child(confirm_button)

	_update_selection_display()


func _make_trait_button(index: int) -> Button:
	var trait_data: Dictionary = TraitCatalogue.TRAITS[index]
	var button := Button.new()
	button.text = str(trait_data["name"]) + "\n" + str(trait_data["description"])
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(0, 72)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	button.add_theme_stylebox_override("normal", _trait_style(Color(0.035, 0.055, 0.09, 0.88), Color(0.55, 0.68, 0.86, 0.75)))
	button.add_theme_stylebox_override("hover", _trait_style(Color(0.10, 0.15, 0.24, 0.95), Color(0.75, 0.88, 1.0, 1.0)))
	button.add_theme_stylebox_override("pressed", _trait_style(Color(0.16, 0.28, 0.42, 0.98), Color(0.45, 0.95, 0.78, 1.0)))
	button.add_theme_stylebox_override("focus", _trait_style(Color(0.10, 0.15, 0.24, 0.95), Color(0.75, 0.88, 1.0, 1.0)))
	_apply_font(button)
	button.toggled.connect(_on_trait_toggled.bind(index))
	trait_buttons.append(button)
	return button


func _trait_style(fill: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func _apply_font(control: Control) -> void:
	if pixel_font != null:
		control.add_theme_font_override("font", pixel_font)


func _on_trait_toggled(is_selected: bool, trait_index: int) -> void:
	if choice_locked:
		return
	if is_selected:
		if selected_traits.size() >= CANDIDATE_COUNT:
			trait_buttons[trait_index].set_pressed_no_signal(false)
			return
		if not selected_traits.has(trait_index):
			selected_traits.append(trait_index)
	else:
		selected_traits.erase(trait_index)
	_update_selection_display()


func _update_selection_display() -> void:
	if count_label == null:
		return
	count_label.text = "CANDIDATES: %d / %d" % [selected_traits.size(), CANDIDATE_COUNT]
	confirm_button.disabled = selected_traits.size() != CANDIDATE_COUNT or choice_locked
	if choice_locked:
		return
	if selected_traits.size() < CANDIDATE_COUNT:
		status_label.text = "Select %d more candidates" % (CANDIDATE_COUNT - selected_traits.size())
	else:
		status_label.text = "Ready! Duplicate wins are possible."


func _on_confirm_pressed() -> void:
	if choice_locked:
		get_tree().change_scene_to_file("res://shop_phase.tscn")
		return
	if selected_traits.size() != CANDIDATE_COUNT:
		return

	choice_locked = true
	confirm_button.disabled = true
	confirm_button.text = "SPINNING..."
	for button in trait_buttons:
		button.disabled = true

	var winning_indices: Array[int] = []
	for slot in range(WINNING_SLOTS):
		winning_indices.append(selected_traits[randi_range(0, selected_traits.size() - 1)])

	var candidate_ids: Array[String] = []
	for index in selected_traits:
		candidate_ids.append(str(TraitCatalogue.TRAITS[index]["id"]))

	var winning_ids: Array[String] = []
	var winning_names: Array[String] = []
	for index in winning_indices:
		var winning_trait: Dictionary = TraitCatalogue.TRAITS[index]
		winning_ids.append(str(winning_trait["id"]))
		winning_names.append(str(winning_trait["name"]))

	get_tree().root.set_meta("holo_siege_selected_trait_candidates", candidate_ids)
	get_tree().root.set_meta("holo_siege_active_trait_ids", winning_ids)
	get_tree().root.set_meta("holo_siege_active_traits", winning_names)

	status_label.text = "GOOD LUCK!"
	_spin_reel(0, winning_indices[0], 2.3)
	_spin_reel(1, winning_indices[1], 2.9)
	_spin_reel(2, winning_indices[2], 3.5)
	await get_tree().create_timer(3.7).timeout

	var duplicate_count := 0
	for i in range(winning_ids.size()):
		for j in range(i + 1, winning_ids.size()):
			if winning_ids[i] == winning_ids[j]:
				duplicate_count += 1

	if duplicate_count == 3:
		status_label.text = "JACKPOT! ALL 3 MATCH!"
	elif duplicate_count > 0:
		status_label.text = "DOUBLE WIN! DUPLICATE TRAIT!"
	else:
		status_label.text = "3 TRAITS ACTIVATED!"
	count_label.text = "3 ACTIVE SLOTS"
	confirm_button.text = "CONTINUE TO SHOP"
	confirm_button.disabled = false


func _spin_reel(reel_index: int, winning_index: int, duration: float) -> void:
	var elapsed := 0.0
	var step := 0
	while elapsed < duration:
		var preview_index: int = selected_traits[randi_range(0, selected_traits.size() - 1)]
		reel_labels[reel_index].text = str(TraitCatalogue.TRAITS[preview_index]["name"])
		var delay := 0.035 + pow(float(step) / 34.0, 2.0) * 0.16
		await get_tree().create_timer(delay).timeout
		elapsed += delay
		step += 1
	reel_labels[reel_index].text = str(TraitCatalogue.TRAITS[winning_index]["name"])
	reel_labels[reel_index].add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
