class_name Room
extends Node3D
## One puzzle room. Resetting a puzzle simply loads its room again.
## Needs a Marker3D called "Spawn" and an Area3D called "Exit".

signal finished
signal spoke(lines: PackedStringArray)

@export var title := ""
## Whether the player may use the Echo here.
@export var echo_enabled := true
## Shown in the corner when the room begins, if control tips are on.
## Names in braces, such as {swap}, become the key bound to that action.
@export_multiline var tip := ""
## Spoken by the recorded voice when the room begins.
@export var opening_lines: PackedStringArray = []
## Spoken the first time the player enters the Echo in this room.
@export var echo_lines: PackedStringArray = []
## Spoken when the room's door opens.
@export var door_lines: PackedStringArray = []
## Three hints: where to look, what to try, then the solution.
@export_multiline var hints: PackedStringArray = []

var _echo_spoken := false
var _done := false


func _ready() -> void:
	var exit: Area3D = $Exit
	exit.collision_layer = 0
	exit.collision_mask = 4
	exit.body_entered.connect(_on_exit_entered)
	Echo.swapped.connect(_on_swapped)
	for child in get_children():
		if child is Door:
			child.opened.connect(func() -> void: spoke.emit(door_lines))


func spawn_point() -> Transform3D:
	return ($Spawn as Marker3D).global_transform


func _on_swapped(in_echo: bool) -> void:
	if in_echo and not _echo_spoken:
		_echo_spoken = true
		spoke.emit(echo_lines)


func _on_exit_entered(body: Node3D) -> void:
	if body is Player and not _done:
		_done = true
		finished.emit()
