extends Node
## Player options and key bindings, saved between sessions.

signal changed

enum Quality { LOW, MEDIUM, HIGH }

const ACTIONS := [
	["move_forward", "Move forward", "key", KEY_W],
	["move_back", "Move back", "key", KEY_S],
	["move_left", "Move left", "key", KEY_A],
	["move_right", "Move right", "key", KEY_D],
	["jump", "Jump", "key", KEY_SPACE],
	["run", "Run", "key", KEY_SHIFT],
	["interact", "Pick up / put down", "key", KEY_E],
	["capture", "Take a law", "mouse", MOUSE_BUTTON_LEFT],
	["apply", "Give a law", "mouse", MOUSE_BUTTON_RIGHT],
	["swap", "Swap to the Echo", "key", KEY_Q],
	["reset", "Reset the puzzle", "key", KEY_R],
	["hint", "Ask for a hint", "key", KEY_H],
	["pause", "Pause", "key", KEY_ESCAPE],
]

var fov := 80.0
var sensitivity := 1.0
var volume := 0.8
var head_bob := true
var subtitles := true
var tips := true
var fullscreen := false
var quality: int = Quality.MEDIUM

## action -> [device, code], where device is "key" or "mouse".
var bindings: Dictionary = {}

var _path := "user://settings.cfg"


func _ready() -> void:
	if "--test" in OS.get_cmdline_user_args():
		_path = ""
	for action: Array in ACTIONS:
		InputMap.add_action(action[0])
		bindings[action[0]] = [action[2], action[3]]
	_load()
	_apply_bindings()
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	if DisplayServer.get_name() != "headless" and _path != "":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if fullscreen != (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(mode)
	var viewport := get_viewport()
	viewport.scaling_3d_scale = [0.6, 0.8, 1.0][quality]
	viewport.msaa_3d = Viewport.MSAA_2X if quality == Quality.HIGH else Viewport.MSAA_DISABLED
	changed.emit()


func shadows_on() -> bool:
	return quality != Quality.LOW


func rebind(action: String, event: InputEvent) -> bool:
	var binding: Array
	if event is InputEventKey:
		binding = ["key", event.physical_keycode if event.physical_keycode != 0 else event.keycode]
	elif event is InputEventMouseButton:
		binding = ["mouse", event.button_index]
	else:
		return false
	# Two actions never share a key: the other one takes this action's old key.
	for other: String in bindings:
		if other != action and bindings[other] == binding:
			bindings[other] = bindings[action]
	bindings[action] = binding
	_apply_bindings()
	save_settings()
	changed.emit()
	return true


func reset_bindings() -> void:
	for action: Array in ACTIONS:
		bindings[action[0]] = [action[2], action[3]]
	_apply_bindings()
	save_settings()
	changed.emit()


func key_name(action: String) -> String:
	var binding: Array = bindings[action]
	if binding[0] == "mouse":
		match int(binding[1]):
			MOUSE_BUTTON_LEFT: return "Left click"
			MOUSE_BUTTON_RIGHT: return "Right click"
			MOUSE_BUTTON_MIDDLE: return "Middle click"
		return "Mouse %d" % binding[1]
	var code := int(binding[1])
	if DisplayServer.get_name() != "headless":
		var local := DisplayServer.keyboard_get_keycode_from_physical(code)
		if local != 0:
			code = local
	return OS.get_keycode_string(code)


func save_settings() -> void:
	if _path == "":
		return
	var file := ConfigFile.new()
	for key: String in ["fov", "sensitivity", "volume", "head_bob", "subtitles", "tips", "fullscreen", "quality"]:
		file.set_value("options", key, get(key))
	for action: String in bindings:
		file.set_value("bindings", action, bindings[action])
	file.save(_path)


func _load() -> void:
	var file := ConfigFile.new()
	if _path == "" or file.load(_path) != OK:
		return
	fov = clampf(float(file.get_value("options", "fov", fov)), 60.0, 110.0)
	sensitivity = clampf(float(file.get_value("options", "sensitivity", sensitivity)), 0.1, 3.0)
	volume = clampf(float(file.get_value("options", "volume", volume)), 0.0, 1.0)
	head_bob = bool(file.get_value("options", "head_bob", head_bob))
	subtitles = bool(file.get_value("options", "subtitles", subtitles))
	tips = bool(file.get_value("options", "tips", tips))
	fullscreen = bool(file.get_value("options", "fullscreen", fullscreen))
	quality = clampi(int(file.get_value("options", "quality", quality)), 0, 2)
	for action: String in bindings:
		var saved: Variant = file.get_value("bindings", action, null)
		if saved is Array and saved.size() == 2 and saved[0] in ["key", "mouse"]:
			bindings[action] = [saved[0], int(saved[1])]


func _apply_bindings() -> void:
	for action: String in bindings:
		InputMap.action_erase_events(action)
		var binding: Array = bindings[action]
		if binding[0] == "mouse":
			var click := InputEventMouseButton.new()
			click.button_index = int(binding[1]) as MouseButton
			InputMap.action_add_event(action, click)
		else:
			var key := InputEventKey.new()
			key.physical_keycode = int(binding[1]) as Key
			InputMap.action_add_event(action, key)
