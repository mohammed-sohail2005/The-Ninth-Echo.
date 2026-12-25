class_name Hud
extends CanvasLayer
## In play the screen shows only a crosshair and the held law. Everything else
## (voice, hints, messages) appears for a moment and fades.

var _crosshair: Crosshair
var _law_icon: TextureRect
var _law_name: Label
var _prompt: Label
var _message: Label
var _title: Label
var _subtitle: Label
var _hint: Label
var _queue: Array[String] = []
var _line_time := 0.0
var _message_time := 0.0
var _hint_time := 0.0
var _title_tween: Tween


class Crosshair:
	extends Control
	var law := -1

	func _draw() -> void:
		if law < 0:
			draw_circle(Vector2.ZERO, 2.2, Color(1, 1, 1, 0.75), true, -1.0, true)
			return
		var color: Color = Laws.COLORS[law]
		draw_circle(Vector2.ZERO, 2.2, color, true, -1.0, true)
		draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 40, color, 2.0, true)


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_crosshair = Crosshair.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crosshair)

	_prompt = _label(root, 17, Control.PRESET_CENTER, Vector2(-400, 34), Vector2(800, 28))
	_message = _label(root, 19, Control.PRESET_CENTER, Vector2(-400, 72), Vector2(800, 30))
	_title = _label(root, 40, Control.PRESET_CENTER_TOP, Vector2(-500, 110), Vector2(1000, 60))
	_title.add_theme_font_override("font", Menu.title_font())
	_title.modulate.a = 0.0
	_subtitle = _label(root, 22, Control.PRESET_CENTER_BOTTOM, Vector2(-430, -150), Vector2(860, 64))
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint = _label(root, 19, Control.PRESET_TOP_LEFT, Vector2(28, 28), Vector2(430, 0))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.04, 0.04, 0.07, 0.82)
	paper.border_color = Color(1, 1, 1, 0.25)
	paper.border_width_left = 3
	paper.set_content_margin_all(14)
	_hint.add_theme_stylebox_override("normal", paper)

	var holder := HBoxContainer.new()
	holder.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	holder.position = Vector2(-150, -66)
	holder.size = Vector2(300, 40)
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_theme_constant_override("separation", 10)
	root.add_child(holder)
	_law_icon = TextureRect.new()
	_law_icon.custom_minimum_size = Vector2(36, 36)
	_law_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_law_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	holder.add_child(_law_icon)
	_law_name = Label.new()
	_law_name.add_theme_font_size_override("font_size", 20)
	_law_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_outline(_law_name)
	holder.add_child(_law_name)
	clear()


func clear() -> void:
	_queue.clear()
	_line_time = 0.0
	_subtitle.text = ""
	_message.text = ""
	_hint.visible = false
	set_prompt("")
	set_aim(-1)
	show_law(Laws.NONE)


func show_law(law: int) -> void:
	_law_icon.texture = Laws.ICONS[law]
	_law_icon.visible = law != Laws.NONE
	_law_icon.modulate = Laws.COLORS[law]
	_law_name.text = Laws.NAMES[law] if law != Laws.NONE else ""
	_law_name.modulate = Laws.COLORS[law]


func set_aim(law: int) -> void:
	_crosshair.law = law
	_crosshair.queue_redraw()


func set_prompt(text: String) -> void:
	_prompt.text = text


func show_message(text: String) -> void:
	_message.text = text
	_message_time = 2.2


func show_title(text: String) -> void:
	_title.text = text
	_title.modulate.a = 0.0
	if _title_tween:
		_title_tween.kill()
	_title_tween = create_tween()
	_title_tween.tween_property(_title, "modulate:a", 1.0, 0.8)
	_title_tween.tween_interval(2.0)
	_title_tween.tween_property(_title, "modulate:a", 0.0, 1.2)


func show_hint(text: String, number: int, total: int) -> void:
	_show_panel("Hint %d of %d\n%s" % [number, total, text])


func show_tip(text: String) -> void:
	_show_panel(_with_keys(text))


func _show_panel(text: String) -> void:
	_hint.text = text
	_hint.visible = true
	_hint.reset_size()
	_hint.size.x = 430
	_hint_time = 10.0


func show_fragment(text: String) -> void:
	_queue.push_front("Fragment found: " + text)
	_line_time = minf(_line_time, 0.1)


func say(lines: PackedStringArray) -> void:
	for line in lines:
		_queue.append(_with_keys(line))


## Replaces {action} with the key the player has bound to it.
func _with_keys(text: String) -> String:
	for action: String in Settings.bindings:
		text = text.replace("{%s}" % action, Settings.key_name(action))
	return text


func _process(delta: float) -> void:
	_message_time -= delta
	_message.modulate.a = clampf(_message_time * 2.0, 0.0, 1.0)
	_hint_time -= delta
	if _hint_time <= 0.0:
		_hint.visible = false
	_line_time -= delta
	if _line_time <= 0.0:
		if _queue.is_empty():
			_subtitle.text = ""
		else:
			_subtitle.text = _queue.pop_front()
			_line_time = 1.8 + _subtitle.text.length() * 0.055
	_subtitle.visible = Settings.subtitles


func _label(parent: Control, font_size: int, preset: Control.LayoutPreset, at: Vector2, area: Vector2) -> Label:
	var label := Label.new()
	label.set_anchors_preset(preset)
	label.position = at
	label.size = area
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	_outline(label)
	parent.add_child(label)
	return label


func _outline(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
