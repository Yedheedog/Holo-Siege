extends Control


func _ready() -> void:
	var background := TextureRect.new()
	background.texture = load("res://bg.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.055, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layout.custom_minimum_size = Vector2(650, 300)
	layout.position = Vector2(-325, -150)
	layout.add_theme_constant_override("separation", 18)
	add_child(layout)

	var title := Label.new()
	title.text = "BATTLE PHASE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	_apply_font(title)
	layout.add_child(title)

	var message := Label.new()
	message.text = "Battle simulation is not implemented yet.\nYour Siege setup has been saved for this placeholder phase."
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size", 20)
	_apply_font(message)
	layout.add_child(message)

	var back_button := Button.new()
	back_button.text = "RETURN TO SHOP (TEST)"
	back_button.custom_minimum_size = Vector2(280, 58)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_button.add_theme_font_size_override("font_size", 18)
	_apply_font(back_button)
	back_button.pressed.connect(_return_to_shop)
	layout.add_child(back_button)


func _apply_font(control: Control) -> void:
	var font := load("res://CutePixel.ttf") as Font
	if font != null:
		control.add_theme_font_override("font", font)


func _return_to_shop() -> void:
	get_tree().change_scene_to_file("res://shop_phase.tscn")
