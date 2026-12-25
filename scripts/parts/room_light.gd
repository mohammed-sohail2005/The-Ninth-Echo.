class_name RoomLight
extends Light3D
## A light that cools down in the Echo. Put it on a SpotLight3D or OmniLight3D.
## Overhead shadows help the player judge where floating things are.

@export var room_color := Color(1.0, 0.90, 0.76)
@export var echo_color := Color(0.66, 0.76, 1.0)
@export var casts_shadow := false


func _ready() -> void:
	shadow_bias = 0.05
	_on_settings_changed()
	Settings.changed.connect(_on_settings_changed)


func _process(_delta: float) -> void:
	light_color = room_color.lerp(echo_color, Echo.blend)


func _on_settings_changed() -> void:
	shadow_enabled = casts_shadow and Settings.shadows_on()
