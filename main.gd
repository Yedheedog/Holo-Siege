extends Control

var lives := 5
var wins := 0
var losses := 0
var phase := "ranked"
var inventory := ["Training Sword", "Wooden Shield", "Lucky Charm"]
var equipped: Array = ["", "", "", "", "", "", "", "", ""]

var title_label: Label
var status_label: Label
var grid: GridContainer
var inventory_label: Label
var log_label: Label

func _ready() -> void:
    _build_ui()
    _refresh()

func _build_ui() -> void:
    var background := ColorRect.new()
    background.color = Color("#151322")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 24)
    margin.add_theme_constant_override("margin_right", 24)
    margin.add_theme_constant_override("margin_top", 28)
    margin.add_theme_constant_override("margin_bottom", 24)
    add_child(margin)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 14)
    margin.add_child(column)

    title_label = Label.new()
    title_label.text = "HOLO SIEGE"
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 34)
    column.add_child(title_label)

    status_label = Label.new()
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(status_label)

    var section := Label.new()
    section.text = "YOUR TOWER — 9 EQUIPMENT SLOTS"
    section.add_theme_font_size_override("font_size", 18)
    column.add_child(section)

    grid = GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    column.add_child(grid)

    for i in range(9):
        var slot := Button.new()
        slot.custom_minimum_size = Vector2(0, 92)
        slot.text = "Slot %d\nEmpty" % (i + 1)
        slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        slot.pressed.connect(_on_slot_pressed.bind(i))
        grid.add_child(slot)

    var inv_title := Label.new()
    inv_title.text = "INVENTORY"
    inv_title.add_theme_font_size_override("font_size", 18)
    column.add_child(inv_title)

    inventory_label = Label.new()
    inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(inventory_label)

    var equip_button := Button.new()
    equip_button.text = "Equip next available item"
    equip_button.custom_minimum_size.y = 54
    equip_button.pressed.connect(_equip_next)
    column.add_child(equip_button)

    var fight_button := Button.new()
    fight_button.text = "Start practice battle"
    fight_button.custom_minimum_size.y = 58
    fight_button.pressed.connect(_practice_battle)
    column.add_child(fight_button)

    var reset_button := Button.new()
    reset_button.text = "Start new run"
    reset_button.custom_minimum_size.y = 48
    reset_button.pressed.connect(_new_run)
    column.add_child(reset_button)

    log_label = Label.new()
    log_label.text = "Welcome! Equip items, then try a practice battle."
    log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(log_label)

func _refresh() -> void:
    status_label.text = "Phase: %s   |   Wins: %d   |   Losses: %d   |   Lives: %d" % [phase.capitalize(), wins, losses, lives]
    inventory_label.text = "Available: " + (", ".join(inventory) if not inventory.is_empty() else "None")
    for i in range(9):
        var slot_button := grid.get_child(i) as Button
        var item_name: String = equipped[i]
        slot_button.text = "Slot %d\n%s" % [i + 1, item_name if item_name != "" else "Empty"]

func _on_slot_pressed(index: int) -> void:
    if equipped[index] != "":
        inventory.append(equipped[index])
        equipped[index] = ""
        log_label.text = "Unequipped item from slot %d." % (index + 1)
    else:
        log_label.text = "Slot %d is empty. Use the equip button." % (index + 1)
    _refresh()

func _equip_next() -> void:
    if inventory.is_empty():
        log_label.text = "Your inventory is empty."
        return
    for i in range(9):
        if equipped[i] == "":
            equipped[i] = inventory.pop_front()
            log_label.text = "Equipped %s in slot %d." % [equipped[i], i + 1]
            _refresh()
            return
    log_label.text = "All 9 slots are full."

func _practice_battle() -> void:
    if phase == "ended":
        log_label.text = "This run has ended. Start a new run."
        return

    var power := 0
    for item in equipped:
        if item != "":
            power += 1

    var player_wins := power >= 2 or randf() > 0.5
    if player_wins:
        if phase == "ranked":
            wins += 1
            log_label.text = "Practice result: WIN. Ranked wins: %d/10." % wins
            if wins >= 10:
                phase = "endless"
                log_label.text = "10 ranked wins! +1 Rank (prototype only). Endless phase begins."
        else:
            log_label.text = "Endless result: WIN. No extra rank points."
    else:
        lives -= 1
        losses += 1
        if phase == "ranked":
            log_label.text = "Practice result: LOSS. You lost 1 life."
            if lives <= 0:
                phase = "ended"
                log_label.text = "All 5 lives lost before 10 wins. -1 Rank (prototype only). Run ended."
        else:
            log_label.text = "Endless loss: -1 life."
            if lives <= 0:
                phase = "ended"
                log_label.text = "All lives lost in Endless. Run ended; no extra rank change."
    _refresh()

func _new_run() -> void:
    lives = 5
    wins = 0
    losses = 0
    phase = "ranked"
    log_label.text = "New run started. You have 5 lives."
    _refresh()
