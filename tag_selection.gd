extends Control

const TAG_GROUPS := [
	{"name": "JP", "tags": ["Gen 0", "Gen 1", "Gen 2", "GAMERS", "Gen 3", "Gen 4", "Gen 5", "Gen 6"]},
	{"name": "DEV_IS", "tags": ["RG", "FG"]},
	{"name": "EN", "tags": ["Gen 1", "Gen 2", "Gen 3", "Gen 4"]},
	{"name": "ID", "tags": ["Gen 1", "Gen 2", "Gen 3"]}
]
const MIN_SELECTION := 10
const NORMAL_RECTS := [
	Rect2(67, 58, 196, 103), Rect2(295, 58, 198, 103),
	Rect2(525, 58, 199, 103), Rect2(756, 58, 198, 103),
	Rect2(986, 58, 196, 103), Rect2(1216, 58, 197, 103),
	Rect2(1446, 58, 198, 103), Rect2(1676, 58, 194, 103),
	Rect2(67, 307, 196, 108), Rect2(294, 308, 197, 107),
	Rect2(525, 308, 198, 107), Rect2(756, 308, 197, 107),
	Rect2(987, 307, 195, 108), Rect2(1216, 308, 198, 107),
	Rect2(1447, 307, 197, 108), Rect2(1676, 307, 194, 108),
	Rect2(67, 559, 195, 106)
]
const SELECTED_RECTS := [
	Rect2(67, 187, 196, 82), Rect2(295, 187, 198, 82),
	Rect2(525, 187, 199, 82), Rect2(756, 187, 198, 82),
	Rect2(986, 187, 196, 80), Rect2(1216, 187, 197, 80),
	Rect2(1446, 187, 198, 80), Rect2(1676, 187, 194, 80),
	Rect2(67, 439, 195, 80), Rect2(294, 439, 197, 81),
	Rect2(525, 439, 198, 79), Rect2(756, 439, 197, 79),
	Rect2(987, 439, 195, 79), Rect2(1216, 439, 198, 79),
	Rect2(1447, 439, 197, 79), Rect2(1676, 439, 194, 79),
	Rect2(67, 689, 195, 75)
]

var selected_tags: Array[String] = []
var count_label: Label
var confirm_button: Button
var status_label: Label
var pixel_font: Font
var tag_sheet: Texture2D
var tag_index := 0


func _ready() -> void:
	pixel_font = load("res://CutePixel.ttf") as Font
	tag_sheet = load("res://BackgroundEraser_20261203_153544455.png") as Texture2D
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
	shade.color = Color(0.015, 0.025, 0.055, 0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)

	var heading := Label.new()
	heading.text = "SELECT YOUR UNIT TAGS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 34)
	_apply_font(heading)
	layout.add_child(heading)

	var groups_grid := GridContainer.new()
	groups_grid.columns = 2
	groups_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	groups_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	groups_grid.add_theme_constant_override("h_separation", 14)
	groups_grid.add_theme_constant_override("v_separation", 12)
	layout.add_child(groups_grid)

	for group_data in TAG_GROUPS:
		groups_grid.add_child(_make_group_panel(group_data))

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 18)
	layout.add_child(footer)

	count_label = Label.new()
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_label.add_theme_font_size_override("font_size", 22)
	_apply_font(count_label)
	footer.add_child(count_label)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 16)
	_apply_font(status_label)
	footer.add_child(status_label)

	confirm_button = Button.new()
	confirm_button.text = "CONFIRM TAGS"
	confirm_button.custom_minimum_size = Vector2(220, 58)
	confirm_button.disabled = true
	confirm_button.add_theme_font_size_override("font_size", 20)
	_apply_font(confirm_button)
	confirm_button.pressed.connect(_on_confirm_pressed)
	footer.add_child(confirm_button)

	_update_selection_display()


func _make_group_panel(group_data: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 244)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.055, 0.09, 0.62)
	panel_style.border_color = Color(0.78, 0.88, 1.0, 0.48)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", panel_style)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)

	var group_title := Label.new()
	group_title.text = str(group_data["name"])
	group_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	group_title.add_theme_font_size_override("font_size", 25)
	_apply_font(group_title)
	content.add_child(group_title)

	var tags_grid := GridContainer.new()
	tags_grid.columns = 4
	tags_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tags_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tags_grid.add_theme_constant_override("h_separation", 8)
	tags_grid.add_theme_constant_override("v_separation", 6)
	content.add_child(tags_grid)

	for tag_name in group_data["tags"]:
		tags_grid.add_child(_make_tag_button(str(tag_name), str(group_data["name"]) + ": " + str(tag_name), tag_index))
		tag_index += 1

	return panel


func _make_tag_button(tag_name: String, selection_id: String, sprite_index: int) -> TextureButton:
	var button := TextureButton.new()
	button.toggle_mode = true
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.custom_minimum_size = Vector2(126, 58)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	button.texture_normal = _atlas_region(NORMAL_RECTS[sprite_index])
	button.texture_hover = _atlas_region(NORMAL_RECTS[sprite_index])
	button.texture_pressed = _atlas_region(SELECTED_RECTS[sprite_index])

	var caption := Label.new()
	caption.text = tag_name
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_color_override("font_color", Color(0.10, 0.08, 0.16, 1.0))
	caption.add_theme_color_override("font_shadow_color", Color(1.0, 1.0, 1.0, 0.5))
	caption.add_theme_constant_override("shadow_offset_x", 1)
	caption.add_theme_constant_override("shadow_offset_y", 1)
	caption.add_theme_font_size_override("font_size", 17)
	_apply_font(caption)
	button.add_child(caption)

	button.toggled.connect(_on_tag_toggled.bind(selection_id))
	return button


func _atlas_region(region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = tag_sheet
	atlas.region = region
	return atlas


func _apply_font(control: Control) -> void:
	if pixel_font != null:
		control.add_theme_font_override("font", pixel_font)


func _on_tag_toggled(is_selected: bool, tag_name: String) -> void:
	if is_selected:
		if not selected_tags.has(tag_name):
			selected_tags.append(tag_name)
	else:
		selected_tags.erase(tag_name)
	_update_selection_display()


func _update_selection_display() -> void:
	if count_label == null:
		return
	count_label.text = "SELECTED: %d / 17  (MINIMUM 10)" % selected_tags.size()
	confirm_button.disabled = selected_tags.size() < MIN_SELECTION
	if selected_tags.size() < MIN_SELECTION:
		status_label.text = "Choose %d more" % (MIN_SELECTION - selected_tags.size())
	else:
		status_label.text = "Ready to continue!"


func _on_confirm_pressed() -> void:
	get_tree().root.set_meta("holo_siege_selected_unit_tags", selected_tags.duplicate())
	var scene_error: Error = get_tree().change_scene_to_file("res://trait_selection.tscn")
	if scene_error != OK:
		status_label.text = "Could not open Trait Selection."
