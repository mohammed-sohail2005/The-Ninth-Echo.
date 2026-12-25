extends Node3D
## Game flow: menu, loading rooms, resetting, pausing and the end of the build.

signal room_started(index: int)

enum State { MENU, PLAYING, PAUSED, ENDING }

const ROOMS := [
	"res://scenes/rooms/room_1.tscn",
	"res://scenes/rooms/room_2.tscn",
	"res://scenes/rooms/room_3.tscn",
]
const ROOM_FOG := Color(0.10, 0.075, 0.065)
const ECHO_FOG := Color(0.04, 0.05, 0.11)
const ROOM_AMBIENT := Color(0.80, 0.72, 0.68)
const ECHO_AMBIENT := Color(0.52, 0.60, 0.88)

var state := State.MENU
var room: Room
var room_index := 0

var _hint_level := 0
var _environment := Environment.new()

@onready var player: Player = $Player
@onready var hud: Hud = $Hud
@onready var menu: Menu = $Menu
@onready var _holder: Node3D = $RoomHolder


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for node: Node in [_holder, player, hud]:
		node.process_mode = Node.PROCESS_MODE_PAUSABLE
	_set_up_environment()
	player.lens_changed.connect(func() -> void: hud.show_law(player.lens))
	player.message.connect(hud.show_message)
	player.aim_changed.connect(_update_prompt)
	Settings.changed.connect(_update_prompt)
	menu.continue_pressed.connect(func() -> void: play_room(Progress.room))
	menu.new_game_pressed.connect(_on_new_game)
	menu.resume_pressed.connect(resume)
	menu.reset_pressed.connect(func() -> void:
		resume()
		reset_room())
	menu.leave_pressed.connect(show_menu)
	menu.quit_pressed.connect(func() -> void: get_tree().quit())
	show_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING \
			and not "--test" in OS.get_cmdline_user_args():
		pause()


func _process(_delta: float) -> void:
	var blend := Echo.blend
	_environment.background_color = ROOM_FOG.lerp(ECHO_FOG, blend)
	_environment.fog_light_color = _environment.background_color
	_environment.ambient_light_color = ROOM_AMBIENT.lerp(ECHO_AMBIENT, blend)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if state == State.PLAYING:
			pause()
		elif state == State.PAUSED:
			menu.go_back()
		get_viewport().set_input_as_handled()
	elif state == State.PLAYING:
		if event.is_action_pressed("reset"):
			reset_room()
		elif event.is_action_pressed("hint"):
			show_next_hint()


func show_menu() -> void:
	get_tree().paused = false
	state = State.MENU
	_load_room(clampi(Progress.room, 0, ROOMS.size() - 1))
	player.in_control = false
	hud.visible = false
	Sfx.set_ambience(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.show_main()


func play_room(index: int) -> void:
	room_index = clampi(index, 0, ROOMS.size() - 1)
	Progress.reach_room(room_index)
	_load_room(room_index)
	state = State.PLAYING
	get_tree().paused = false
	menu.close()
	hud.visible = true
	hud.clear()
	hud.show_title(room.title)
	hud.say(room.opening_lines)
	if Settings.tips and room.tip != "":
		hud.show_tip(room.tip)
	player.in_control = true
	Sfx.set_ambience(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_hint_level = 0
	_update_prompt()
	room_started.emit(room_index)


## Puts everything in the room back as it was. The player keeps found fragments.
func reset_room() -> void:
	_load_room(room_index)
	hud.show_message("Puzzle reset")
	Sfx.play("swap_out", -6.0)


func pause() -> void:
	state = State.PAUSED
	get_tree().paused = true
	player.in_control = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	menu.show_pause()


func resume() -> void:
	state = State.PLAYING
	get_tree().paused = false
	menu.close()
	hud.visible = true
	player.in_control = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func show_next_hint() -> void:
	if room.hints.is_empty():
		return
	hud.show_hint(room.hints[_hint_level], _hint_level + 1, room.hints.size())
	Sfx.play("hint", -4.0)
	_hint_level = (_hint_level + 1) % room.hints.size()


func _load_room(index: int) -> void:
	player.put_down()
	if room:
		_holder.remove_child(room)
		room.queue_free()
	Echo.set_active(false, true)
	room = (load(ROOMS[index]) as PackedScene).instantiate()
	Echo.enabled = room.echo_enabled
	_holder.add_child(room)
	room.finished.connect(_on_room_finished, CONNECT_DEFERRED)
	room.spoke.connect(hud.say)
	for node in room.get_children():
		if node is Fragment:
			node.found.connect(hud.show_fragment)
	player.enter_room(room.spawn_point())


func _on_new_game() -> void:
	Progress.start_over()
	play_room(0)


func _on_room_finished() -> void:
	if state != State.PLAYING:
		return
	if room_index + 1 < ROOMS.size():
		play_room(room_index + 1)
		return
	state = State.ENDING
	player.in_control = false
	hud.visible = false
	Progress.finished = true
	Progress.reach_room(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.show_ending()


func _update_prompt() -> void:
	if state != State.PLAYING:
		return
	var target := player.aimed
	hud.set_aim(target.law if target else -1)
	if not Settings.tips or target == null:
		hud.set_prompt("")
		return
	var parts: PackedStringArray = []
	if player.carrying:
		parts.append("[%s] Put down" % Settings.key_name("interact"))
	elif target.law == Laws.LIGHT and player.eye().distance_to(target.global_position) <= Player.CARRY_REACH + 1.0:
		parts.append("[%s] Pick up" % Settings.key_name("interact"))
	if target.law != Laws.NONE and target.law != player.lens:
		if player.lens == Laws.NONE:
			parts.append("[%s] Take %s" % [Settings.key_name("capture"), Laws.NAMES[target.law]])
		else:
			parts.append("[%s] Trade %s for %s" % [
					Settings.key_name("apply"), Laws.NAMES[player.lens], Laws.NAMES[target.law]])
	elif target.law == Laws.NONE and player.lens != Laws.NONE:
		parts.append("[%s] Give %s" % [Settings.key_name("apply"), Laws.NAMES[player.lens]])
	hud.set_prompt("     ".join(parts))


func _set_up_environment() -> void:
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_energy = 0.42
	_environment.fog_enabled = true
	_environment.fog_density = 0.018
	_environment.fog_sky_affect = 0.0
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.5
	_environment.glow_bloom = 0.05
	($WorldEnvironment as WorldEnvironment).environment = _environment
