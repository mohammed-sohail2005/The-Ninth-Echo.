extends Node
## Saved progress: the room to continue from and the fragments found.

var room := 0
var has_save := false
var finished := false
var fragments: Dictionary = {}

var _path := "user://progress.cfg"


func _ready() -> void:
	# Automated tests must never touch a real save.
	if "--test" in OS.get_cmdline_user_args():
		_path = "user://test_progress_%d.cfg" % OS.get_process_id()
	load_progress()


func load_progress() -> void:
	var file := ConfigFile.new()
	if file.load(_path) != OK:
		return
	has_save = true
	room = int(file.get_value("progress", "room", 0))
	finished = bool(file.get_value("progress", "finished", false))
	fragments = {}
	for id: String in file.get_value("progress", "fragments", []):
		fragments[id] = true


func save_progress() -> void:
	var file := ConfigFile.new()
	file.set_value("progress", "room", room)
	file.set_value("progress", "finished", finished)
	file.set_value("progress", "fragments", fragments.keys())
	var error := file.save(_path)
	if error != OK:
		push_warning("Could not save progress: %s" % error_string(error))
	has_save = error == OK


func start_over() -> void:
	room = 0
	finished = false
	fragments = {}
	save_progress()


func reach_room(index: int) -> void:
	room = index
	save_progress()


func collect(id: String) -> void:
	fragments[id] = true
	save_progress()


func delete_test_save() -> void:
	if _path.begins_with("user://test_"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))
