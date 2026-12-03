extends Control

const MIN_TRAITS := 4
const TRAIT_NAMES := [
	"Trait 01", "Trait 02", "Trait 03", "Trait 04", "Trait 05",
	"Trait 06", "Trait 07", "Trait 08", "Trait 09", "Trait 10",
	"Trait 11", "Trait 12", "Trait 13", "Trait 14", "Trait 15",
	"Trait 16", "Trait 17", "Trait 18", "Trait 19", "Trait 20"
]

var selected_traits: Array[int] = []
var trait_buttons: Array[Button] = []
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
	shade.color = Color(0.015, 0.025, 0.055, 0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)

	var heading := Label.new()
	heading.text = "SELECT YOUR TRAITS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 34)
	_apply_font(heading)
	layout.add_child(heading)

	var instruction := Label.new()
	instruction.text = "Choose 4 traits. The game will randomly activate 1 of your choices."
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 18)
	_apply_font(instruction)
	layout.add_child(instruction)

	var traits_grid := GridContainer.new()
	traits_grid.columns = 5
	traits_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	traits_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	traits_grid.add_theme_constant_override("h_separation", 10)
	traits_grid.add_theme_constant_override("v_separation", 8)
	layout.add_child(traits_grid)

	for i in range(TRAIT_NAMES.size()):
		traits_grid.add_child(_make_trait_button(i))

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 20)
	layout.add_child(footer)

	count_label = Label.new()
	count_label.add_theme_font_size_override("font_size", 21)
	_apply_font(count_label)
	footer.add_child(count_label)

	status_label = Label.new()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 18)
	_apply_font(status_label)
	footer.add_child(status_label)

	confirm_button = Button.new()
	confirm_button.text = "CONFIRM 4 TRAITS"
	confirm_button.custom_minimum_size = Vector2(240, 54)
	confirm_button.disabled = true
	confirm_button.add_theme_font_size_override("font_size", 19)
	_apply_font(confirm_button)
	confirm_button.pressed.connect(_on_confirm_pressed)
	footer.add_child(confirm_button)

	_update_selection_display()


func _make_trait_button(index: int) -> Button:
	var button := Button.new()
	button.text = TRAIT_NAMES[index] + "\nPlaceholder description"
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(0, 88)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	button.add_theme_stylebox_override("normal", _trait_style(Color(0.035, 0.055, 0.09, 0.86), Color(0.55, 0.68, 0.86, 0.75)))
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
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style


func _apply_font(control: Control) -> void:
	if pixel_font != null:
		control.add_theme_font_override("font", pixel_font)


func _on_trait_toggled(is_selected: bool, trait_index: int) -> void:
	if choice_locked:
		return
	if is_selected:
		if selected_traits.size() >= MIN_TRAITS:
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
	count_label.text = "SELECTED: %d / 4" % selected_traits.size()
	confirm_button.disabled = selected_traits.size() != MIN_TRAITS or choice_locked
	if choice_locked:
		return
	if selected_traits.size() < MIN_TRAITS:
		status_label.text = "Choose %d more" % (MIN_TRAITS - selected_traits.size())
	else:
		status_label.text = "Ready to randomly choose 1!"


func _on_confirm_pressed() -> void:
	if selected_traits.size() != MIN_TRAITS or choice_locked:
		return

	choice_locked = true
	var chosen_index: int = selected_traits[randi_range(0, selected_traits.size() - 1)]
	var chosen_trait: String = TRAIT_NAMES[chosen_index]
	get_tree().root.set_meta("holo_siege_selected_trait_options", selected_traits.duplicate())
	get_tree().root.set_meta("holo_siege_active_trait", chosen_trait)

	for button in trait_buttons:
		button.disabled = true

	status_label.text = "RANDOM PICK: " + chosen_trait
	count_label.text = "4 TRAITS SELECTED"
	confirm_button.text = "TRAIT LOCKED"
	confirm_button.disabled = true
