class_name Menu
extends CanvasLayer
## Main menu, pause menu, options, key bindings and the end screen.

signal continue_pressed
signal new_game_pressed
signal resume_pressed
signal reset_pressed
signal leave_pressed
signal quit_pressed

const MEMORY := "A telephone rings in a dark hallway. You are standing right beside it.\n" \
		+ "You are not picking it up. You are counting."

var _shade: ColorRect
var _box: VBoxContainer
var _title: Label
var _screen: Callable
var _parent_screen: Callable
var _options_parent: Callable
var _waiting_for := ""
var _waiting_button: Button


static func title_font() -> Font:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Cambria", "Times New Roman", "serif"])
	return font


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.02, 0.02, 0.04, 0.72)
	add_child(_shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.theme = _make_theme()
	add_child(center)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 460
	_box.add_theme_constant_override("separation", 9)
	center.add_child(_box)


func close() -> void:
	visible = false
	_waiting_for = ""


func go_back() -> void:
	if _waiting_for != "":
		return
	if _parent_screen.is_valid():
		_parent_screen.call()
	elif _screen == show_pause:
		resume_pressed.emit()


func show_main() -> void:
	_begin("The Ninth Echo", show_main, Callable())
	if Progress.has_save and (Progress.room > 0 or Progress.finished):
		_button("Continue" if Progress.room > 0 else "Play again", continue_pressed.emit)
	var fresh := not Progress.has_save or (Progress.room == 0 and Progress.fragments.is_empty())
	var new_game := _button("New game", Callable())
	new_game.pressed.connect(func() -> void:
		if fresh or new_game.has_meta("sure"):
			new_game_pressed.emit()
		else:
			new_game.set_meta("sure", true)
			new_game.text = "Erase saved progress? Press again")
	_button("Options", show_options)
	_button("Quit", quit_pressed.emit)
	_note("Early build: 3 rooms")


func show_pause() -> void:
	_begin("Paused", show_pause, Callable())
	_button("Resume", resume_pressed.emit)
	_button("Reset puzzle", reset_pressed.emit)
	_button("Options", show_options)
	_button("Save and leave", leave_pressed.emit)


func show_ending() -> void:
	_begin("Memory 1 of 9", show_ending, Callable())
	_note(MEMORY, 21)
	_note("Fragments found: %d of 3" % Progress.fragments.size())
	_note("This is the end of the current build.")
	_button("Main menu", leave_pressed.emit)


func show_options() -> void:
	var back := _parent_screen if _screen in [show_options, show_controls] else _screen
	if _screen == show_controls:
		back = _options_parent
	_options_parent = back
	_begin("Options", show_options, back)
	_slider("Field of view", 60, 110, 1, "fov", "%d°")
	_slider("Mouse speed", 0.1, 3.0, 0.05, "sensitivity", "%.2f")
	_slider("Volume", 0.0, 1.0, 0.05, "volume", "%.2f")
	_choice("Graphics", ["Low", "Medium", "High"], "quality")
	_toggle("Head bob", "head_bob")
	_toggle("Subtitles", "subtitles")
	_toggle("Control tips", "tips")
	_toggle("Full screen", "fullscreen")
	_button("Controls", show_controls)
	_button("Back", go_back)




func show_controls() -> void:
	_begin("Controls", show_controls, show_options)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	_box.add_child(grid)
	for action: Array in Settings.ACTIONS:
		var label := Label.new()
		label.text = action[1]
		label.custom_minimum_size.x = 170
		grid.add_child(label)
		var button := Button.new()
		button.text = Settings.key_name(action[0])
		button.custom_minimum_size.x = 150
		button.pressed.connect(func() -> void:
			Sfx.play("click")
			_waiting_for = action[0]
			_waiting_button = button
			button.text = "Press a key...")
		grid.add_child(button)
	_button("Restore defaults", func() -> void:
		Settings.reset_bindings()
		show_controls())
	_button("Back", go_back)


func _input(event: InputEvent) -> void:
	if _waiting_for == "" or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	Settings.rebind(_waiting_for, event)
	_waiting_for = ""
	show_controls()


func _begin(title: String, screen: Callable, parent_screen: Callable) -> void:
	visible = true
	_screen = screen
	_parent_screen = parent_screen
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_title = Label.new()
	_title.text = title
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", title_font())
	_title.add_theme_font_size_override("font_size", 58 if screen == show_main else 38)
	_title.add_theme_color_override("font_color", Color(0.98, 0.92, 0.82))
	_box.add_child(_title)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	_box.add_child(gap)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(func() -> void: Sfx.play("click"))
	if action.is_valid():
		button.pressed.connect(action)
	_box.add_child(button)
	return button


func _note(text: String, font_size := 16) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 740 if font_size > 18 else 460
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.80, 0.78, 0.76))
	_box.add_child(label)


func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 150
	row.add_child(label)
	_box.add_child(row)
	return row


func _slider(text: String, low: float, high: float, step: float, key: String, format: String) -> void:
	var row := _row(text)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = Settings.get(key)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var number := Label.new()
	number.text = format % slider.value
	number.custom_minimum_size.x = 56
	row.add_child(number)
	slider.value_changed.connect(func(value: float) -> void:
		number.text = format % value
		_change(key, value))


func _toggle(text: String, key: String) -> void:
	var row := _row(text)
	var check := CheckButton.new()
	check.button_pressed = Settings.get(key)
	check.toggled.connect(func(on: bool) -> void: _change(key, on))
	row.add_child(check)


func _choice(text: String, options: Array, key: String) -> void:
	var row := _row(text)
	for i in options.size():
		var button := Button.new()
		button.text = options[i]
		button.toggle_mode = true
		button.button_pressed = Settings.get(key) == i
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			_change(key, i)
			for other in row.get_children():
				if other is Button:
					other.set_pressed_no_signal(other == button))
		row.add_child(button)


func _change(key: String, value: Variant) -> void:
	Settings.set(key, value)
	Settings.apply()
	Settings.save_settings()


func _make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 19
	for state: Array in [
			["normal", Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.14)],
			["hover", Color(1.0, 0.72, 0.28, 0.16), Color(1.0, 0.72, 0.28, 0.8)],
			["pressed", Color(0.36, 0.84, 1.0, 0.22), Color(0.36, 0.84, 1.0, 0.9)],
			["focus", Color(0, 0, 0, 0), Color(1.0, 0.72, 0.28, 0.8)]]:
		var style := StyleBoxFlat.new()
		style.bg_color = state[1]
		style.border_color = state[2]
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(8)
		theme.set_stylebox(state[0], "Button", style)
	return theme
