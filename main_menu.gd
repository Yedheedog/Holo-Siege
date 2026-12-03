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
	panel.anchor_left = 0.08
	panel.anchor_top = 0.70
	panel.anchor_right = 0.92
	panel.anchor_bottom = 0.97
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.055, 0.09, 0.88)
	panel_style.border_color = Color(0.10, 0.88, 0.95, 0.85)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 18
	layout.offset_top = 12
	layout.offset_right = -18
	layout.offset_bottom = -10
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)

	var buttons := HBoxContainer.new()
	buttons.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buttons.add_theme_constant_override("separation", 12)
	layout.add_child(buttons)

	var play_button := _make_button("PLAY")
	buttons.add_child(play_button)
	play_button.pressed.connect(_on_play_pressed)

	var inventory_button := _make_button("INVENTORY")
	buttons.add_child(inventory_button)
	inventory_button.pressed.connect(_show_message.bind("Inventory screen is coming soon."))

	var collection_button := _make_button("COLLECTION")
	buttons.add_child(collection_button)
	collection_button.pressed.connect(_show_message.bind("Collection screen is coming soon."))

	var settings_button := _make_button("SETTINGS")
	buttons.add_child(settings_button)
	settings_button.pressed.connect(_show_message.bind("Settings screen is coming soon."))

	status_label = Label.new()
	status_label.text = "Choose PLAY to enter the game."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color(0.78, 0.94, 1.0))
	status_label.add_theme_font_size_override("font_size", 18)
	layout.add_child(status_label)


func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 62)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color(0.92, 0.99, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.20, 0.28, 0.96)
	normal.border_color = Color(0.12, 0.78, 0.88, 0.95)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 12
	normal.content_margin_right = 12

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.04, 0.38, 0.48, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.02, 0.12, 0.19, 1.0)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	return button


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://main.tscn")


func _show_message(message: String) -> void:
	status_label.text = message
