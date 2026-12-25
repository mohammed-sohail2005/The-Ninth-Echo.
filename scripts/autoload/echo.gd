extends Node
## Which world the player is in: the Room or its Echo.
## Both share one layout and one set of objects. In the Echo, loose things rise.

signal swapped(in_echo: bool)

const BLEND_TIME := 0.45

## True while the player is in the Echo.
var active := false
## False in rooms that have not introduced the Echo yet.
var enabled := false
## 0 in the Room, 1 in the Echo, in between while the look changes over.
var blend := 0.0

var _tween: Tween


func set_active(value: bool, instant := false) -> void:
	var changed := value != active
	active = value
	if _tween:
		_tween.kill()
	if instant:
		_set_blend(1.0 if value else 0.0)
	else:
		_tween = create_tween()
		_tween.tween_method(_set_blend, blend, 1.0 if value else 0.0, BLEND_TIME)
	if changed or instant:
		swapped.emit(active)


func _set_blend(value: float) -> void:
	blend = value
	RenderingServer.global_shader_parameter_set("echo_amount", value)
